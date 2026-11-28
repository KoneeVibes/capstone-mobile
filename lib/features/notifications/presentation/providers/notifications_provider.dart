import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_session.dart';
import '../../../../core/network/api_provider.dart';
import '../../../../core/utils/push_messaging.dart';
import '../../data/datasources/notifications_remote_datasource.dart';
import '../../data/models/app_notification_model.dart';
import '../../data/repositories/notifications_repository_impl.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>(
  (ref) => NotificationsRepositoryImpl(
    NotificationsRemoteDataSourceImpl(ref.watch(apiClientProvider)),
  ),
);

class NotificationsNotifier extends AsyncNotifier<List<AppNotification>> {
  @override
  Future<List<AppNotification>> build() async {
    if (ref.watch(sessionProvider) == null) return untilSignedIn();
    final result = await ref
        .watch(notificationsRepositoryProvider)
        .fetchNotifications();
    return result.unwrapOrThrow();
  }

  /// Re-reads the list, keeping the current one on screen meanwhile.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // The screen renders the failure from state.
    }
  }

  /// Marks [id] read here at once, then on the server (ADR 0039). A failed
  /// receipt isn't shown: the next load brings the server's answer back.
  Future<void> markRead(String id) async {
    final current = state.value;
    if (current == null) return;
    if (current.every((item) => item.id != id || item.isRead)) return;
    state = AsyncData([
      for (final item in current) item.id == id ? item.markRead() : item,
    ]);
    await ref.read(notificationsRepositoryProvider).markRead(id);
  }
}

final notificationsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationsNotifier,
      List<AppNotification>
    >(NotificationsNotifier.new);

/// Whether the bell shows its dot.
final hasUnreadNotificationsProvider = Provider.autoDispose<bool>(
  (ref) =>
      ref.watch(notificationsProvider).value?.any((item) => !item.isRead) ??
      false,
);

/// A push read as the record it announces (ADR 0040).
AppNotification notificationFromPush(PushMessage push) =>
    AppNotificationModel.fromPush(push);
