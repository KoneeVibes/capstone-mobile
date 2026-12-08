import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'error/app_failures.dart';
import 'result.dart';

/// One push: its `data` (FCM sends every value as a string) and the
/// title and body the system shows.
class PushMessage extends Equatable {
  const PushMessage({required this.data, this.title, this.body});

  final Map<String, dynamic> data;
  final String? title;
  final String? body;

  @override
  List<Object?> get props => [data, title, body];
}

/// The platform calls [PushMessaging] sits on, so tests skip the channel.
abstract class PushBackend {
  /// Whether the user allows notifications.
  Future<bool> requestPermission();

  /// Registers this install with FCM, which then reaches it by its FID.
  Future<void> register();

  Stream<PushMessage> get received;

  Stream<PushMessage> get opened;

  /// The push whose tap launched the app, once.
  Future<PushMessage?> launchedWith();
}

/// Push delivery (ADR 0040). The backend addresses this install by the FID
/// that sign-in sends, so nothing here talks to the API. Features call this,
/// never firebase_messaging directly (ADR 0009).
class PushMessaging {
  const PushMessaging(this._backend);

  final PushBackend _backend;

  /// Asks for permission and registers. A refusal is an [Err] no one has to
  /// show: the app works without push.
  Future<Result<void>> enable() async {
    try {
      final allowed = await _backend.requestPermission();
      await _backend.register();
      return allowed ? const Ok(null) : const Err(AppFailures.notificationsOff);
    } on Object {
      return const Err(AppFailures.notificationsOff);
    }
  }

  /// Pushes that arrive while the app is on screen; the system shows none.
  Stream<PushMessage> get received =>
      _backend.received.handleError((Object _) {});

  /// Taps on a push, starting with the one that launched the app.
  Stream<PushMessage> get opened async* {
    try {
      final launch = await _backend.launchedWith();
      if (launch != null) yield launch;
    } on Object {
      // No launch push to replay; later taps still arrive.
    }
    yield* _backend.opened.handleError((Object _) {});
  }
}

class FirebasePushBackend implements PushBackend {
  const FirebasePushBackend();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
      _ => false,
    };
  }

  @override
  Future<void> register() {
    if (kDebugMode) {
      unawaited(
        _messaging.onRegistered.first.then(
          (fid) => debugPrint('push: registered FID $fid'),
          onError: (Object _) {},
        ),
      );
    }
    return _messaging.register();
  }

  @override
  Stream<PushMessage> get received => FirebaseMessaging.onMessage.map(_toPush);

  @override
  Stream<PushMessage> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map(_toPush);

  @override
  Future<PushMessage?> launchedWith() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _toPush(message);
  }

  static PushMessage _toPush(RemoteMessage message) {
    // Debug only; the backend's payload has differed from what was described.
    if (kDebugMode) {
      debugPrint(
        'push: data ${message.data}, notification '
        '${message.notification?.title} / ${message.notification?.body}',
      );
    }
    return PushMessage(
      data: message.data,
      title: message.notification?.title,
      body: message.notification?.body,
    );
  }
}

/// Override this in tests to skip the platform channels.
final pushMessagingProvider = Provider<PushMessaging>(
  (ref) => const PushMessaging(FirebasePushBackend()),
);
