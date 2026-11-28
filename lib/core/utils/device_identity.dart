import 'package:equatable/equatable.dart';
import 'package:firebase_app_installations/firebase_app_installations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'error/app_failures.dart';
import 'result.dart';

/// What sign-in and sign-out tell the API about this install (ADR 0039).
class DeviceRegistration extends Equatable {
  const DeviceRegistration({
    required this.installationId,
    required this.platform,
  });

  /// The Firebase Installation ID (FID).
  final String installationId;

  /// `android` or `ios`, as the API's enum spells them.
  final String platform;

  @override
  List<Object?> get props => [installationId, platform];
}

/// The platform call [DeviceIdentity] sits on, so tests skip the channel.
abstract class InstallationIdBackend {
  Future<String> id();
}

/// This install's [DeviceRegistration]. Features call this, never
/// firebase_installations directly (ADR 0009).
class DeviceIdentity {
  const DeviceIdentity(this._backend, {required this.platform});

  final InstallationIdBackend _backend;
  final String platform;

  Future<Result<DeviceRegistration>> current() async {
    try {
      final id = await _backend.id();
      if (id.isEmpty) return const Err(AppFailures.deviceUnregistered);
      return Ok(DeviceRegistration(installationId: id, platform: platform));
    } on Object {
      return const Err(AppFailures.deviceUnregistered);
    }
  }
}

class FirebaseInstallationIdBackend implements InstallationIdBackend {
  const FirebaseInstallationIdBackend();

  @override
  Future<String> id() => FirebaseInstallations.instance.getId();
}

/// The API knows only these two; the app ships on nothing else.
String get currentDevicePlatform =>
    defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

/// Override this in tests to sign in without touching platform channels.
final deviceIdentityProvider = Provider<DeviceIdentity>(
  (ref) => DeviceIdentity(
    const FirebaseInstallationIdBackend(),
    platform: currentDevicePlatform,
  ),
);
