import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/navigation/app_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/push_messaging.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_target.dart';
import '../notification_links.dart';
import '../providers/notifications_provider.dart';

/// Turns push on once someone is signed in, shows a push that arrives in the
/// app, and opens the one tapped in the tray (ADR 0040). Sits above the
/// router, so it navigates through [router].
class PushNotificationHandler extends ConsumerStatefulWidget {
  const PushNotificationHandler({
    required this.router,
    required this.linksFor,
    required this.child,
    super.key,
  });

  final GoRouter router;

  /// Each role's routes, as the list screen gets them.
  final NotificationLinks Function(AppRole role) linksFor;

  final Widget child;

  @override
  ConsumerState<PushNotificationHandler> createState() =>
      _PushNotificationHandlerState();
}

class _PushNotificationHandlerState
    extends ConsumerState<PushNotificationHandler> {
  final List<StreamSubscription<PushMessage>> _subscriptions = [];
  late final AppLifecycleListener _lifecycle;

  /// A tapped push waiting for the session and the first real screen.
  AppNotification? _pending;

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushMessagingProvider);
    _subscriptions
      ..add(push.received.listen(_show))
      ..add(push.opened.listen(_queue));
    widget.router.routerDelegate.addListener(_openPendingSoon);
    // A push that landed in the background may have changed the bell's dot.
    _lifecycle = AppLifecycleListener(onResume: _reload);
    ref.listenManual<SessionUser?>(sessionProvider, (previous, next) {
      if (next == null) {
        if (previous != null) _pending = null;
        return;
      }
      if (previous == null) unawaited(push.enable());
      _openPendingSoon();
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    widget.router.routerDelegate.removeListener(_openPendingSoon);
    _lifecycle.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(notificationsProvider);

  void _show(PushMessage push) {
    if (!mounted || ref.read(sessionProvider) == null) return;
    _reload();
    final item = notificationFromPush(push);
    final text = item.title.isNotEmpty ? item.title : item.body;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (text.isEmpty || messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: AppColors.primary,
          persist: false,
          action: pushTarget(item) is NoTarget
              ? null
              : SnackBarAction(
                  label: 'View',
                  textColor: AppColors.textOnPrimary,
                  onPressed: () => unawaited(_open(item)),
                ),
        ),
      );
  }

  void _queue(PushMessage push) {
    _pending = notificationFromPush(push);
    _openPendingSoon();
  }

  // Not inside the router's own notification, which may be mid-navigation.
  void _openPendingSoon() => scheduleMicrotask(_openPending);

  void _openPending() {
    final item = _pending;
    if (!mounted || item == null || !_pastSplash) return;
    if (ref.read(sessionProvider) == null) return;
    _pending = null;
    unawaited(_open(item));
  }

  /// The splash hands off to the root once it has held, which would undo a
  /// navigation made before then.
  bool get _pastSplash {
    final configuration = widget.router.routerDelegate.currentConfiguration;
    if (configuration.isEmpty) return false;
    final path = configuration.uri.path;
    return path != AppRoutes.splashPath && path != AppRoutes.rootPath;
  }

  Future<void> _open(AppNotification push) async {
    // The record is read either way, because reading it is what marks the
    // push opened. Only a push its own category can't place waits for the
    // answer (ADR 0041).
    final read = push.id.isEmpty ? null : _read(push);
    final item = read == null || pushOpensItself(push) ? push : await read;
    final role = ref.read(sessionProvider)?.role;
    if (!mounted || role == null) return;
    openNotificationTarget(
      widget.router,
      pushTarget(item),
      widget.linksFor(role),
    );
  }

  /// Reads the record, which marks it opened and brings the bell's dot in
  /// step. A failure isn't shown: awaited, the push still opens its case
  /// (ADR 0041).
  Future<AppNotification> _read(AppNotification push) async {
    final result = await ref
        .read(notificationsRepositoryProvider)
        .fetchNotification(push.id);
    if (mounted) _reload();
    return result.valueOrNull ?? push;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
