import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/sizing/app_sizing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/error/async_value_x.dart';
import '../../../../shared/widgets/app_shimmer.dart';
import '../../../../shared/widgets/app_state_view.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/entities/notification_target.dart';
import '../providers/notifications_provider.dart';

/// The signed-in user's notifications. A tap marks one read and opens what
/// it is about (ADR 0039).
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({
    required this.caseDetailRouteName,
    required this.chatRouteName,
    required this.disputeRouteName,
    super.key,
  });

  /// The role's case detail, inside its Cases tab. Takes `caseId`.
  final String caseDetailRouteName;

  /// The role's case conversation. Takes `caseId`.
  final String chatRouteName;

  /// The role's dispute. Takes `caseId` and `disputeId`.
  final String disputeRouteName;

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // The bell keeps the list alive, so re-read it on every visit.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(notificationsProvider.notifier).refresh();
    });
  }

  Future<void> _refresh() => ref.read(notificationsProvider.notifier).refresh();

  void _open(AppNotification item) {
    ref.read(notificationsProvider.notifier).markRead(item.id);
    switch (item.target) {
      // Case detail lives in the Cases tab: go there rather than push a
      // second shell over this screen.
      case CaseTarget(:final caseId):
        context.goNamed(
          widget.caseDetailRouteName,
          pathParameters: {'caseId': caseId},
        );
      case ChatTarget(:final caseId):
        context.pushNamed(
          widget.chatRouteName,
          pathParameters: {'caseId': caseId},
        );
      case DisputeTarget(:final caseId, :final disputeId):
        context.pushNamed(
          widget.disputeRouteName,
          pathParameters: {'caseId': caseId, 'disputeId': disputeId},
        );
      case NoTarget():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);
    final items = notifications.value;
    final failure = notifications.failure;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => context.pop(),
        ),
        title: const Text('Notifications', style: AppTextStyles.titleMedium),
      ),
      body: items != null
          ? RefreshIndicator(
              onRefresh: _refresh,
              child: items.isEmpty
                  ? LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: const AppStateView.empty(
                            icon: Icons.feedback_outlined,
                            title: 'No Notifications',
                            message:
                                "We'll let you know when there's something to "
                                'update you on.',
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSizing.screenPadding),
                      itemCount: items.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSizing.space8),
                      itemBuilder: (context, index) => _NotificationTile(
                        item: items[index],
                        onTap: () => _open(items[index]),
                      ),
                    ),
            )
          : failure != null && !notifications.isLoading
          ? AppStateView.failure(
              title: "Couldn't load your notifications.",
              failure: failure,
              onRetry: () => ref.invalidate(notificationsProvider),
            )
          : const _NotificationsSkeleton(),
    );
  }
}

IconData _iconFor(NotificationCategory category) => switch (category) {
  NotificationCategory.paymentValidated => Icons.payments_outlined,
  NotificationCategory.assigned ||
  NotificationCategory.accepted => Icons.assignment_ind_outlined,
  NotificationCategory.pendingInformation => Icons.chat_bubble_outline,
  NotificationCategory.underReview => Icons.fact_check_outlined,
  NotificationCategory.closed => Icons.task_alt,
  NotificationCategory.suspended => Icons.pause_circle_outline,
  NotificationCategory.disputed ||
  NotificationCategory.disputeRejected => Icons.gavel_outlined,
  NotificationCategory.unknown => Icons.campaign_outlined,
};

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: item.isRead ? null : 'Unread',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizing.radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSizing.space8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: AppSizing.iconButtonSize,
                height: AppSizing.iconButtonSize,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSizing.radiusSm),
                ),
                child: Icon(
                  _iconFor(item.category),
                  size: AppSizing.iconMd,
                  color: AppColors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSizing.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: AppTextStyles.titleSmall),
                    const SizedBox(height: AppSizing.space4),
                    Text(
                      item.body,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizing.space8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppFormatters.relative(item.createdAt),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  if (!item.isRead) ...[
                    const SizedBox(height: AppSizing.space8),
                    Container(
                      width: AppSizing.unreadDot,
                      height: AppSizing.unreadDot,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rows shaped like [_NotificationTile] while the first load runs.
class _NotificationsSkeleton extends StatelessWidget {
  const _NotificationsSkeleton();

  static const int _rows = 6;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSizing.screenPadding),
      itemCount: _rows,
      separatorBuilder: (_, _) => const SizedBox(height: AppSizing.space8),
      itemBuilder: (_, _) => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSizing.space8),
        child: AppShimmer(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppShimmerBox.square(
                size: AppSizing.iconButtonSize,
                radius: AppSizing.radiusSm,
              ),
              SizedBox(width: AppSizing.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppShimmerBox(
                      width: AppSizing.space48 * 3,
                      height: AppSizing.space16,
                    ),
                    SizedBox(height: AppSizing.space8),
                    AppShimmerBox(),
                    SizedBox(height: AppSizing.space4),
                    AppShimmerBox(width: AppSizing.space48 * 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
