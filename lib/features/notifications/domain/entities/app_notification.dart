import 'package:equatable/equatable.dart';

import 'notification_target.dart';

/// The API's `category`, which picks the icon and where a tap goes.
enum NotificationCategory {
  paymentValidated('case.payment-validated'),
  disputed('case.disputed'),
  assigned('case.assigned'),
  accepted('case.accepted'),
  pendingInformation('case.pending-information'),
  underReview('case.under-review'),
  closed('case.closed'),
  suspended('case.suspended'),
  disputeRejected('dispute.rejected'),

  /// A category this build does not know yet; shown, never opened.
  unknown('');

  const NotificationCategory(this.apiValue);

  final String apiValue;

  static NotificationCategory fromApi(String? value) => values.firstWhere(
    (category) => category != unknown && category.apiValue == value,
    orElse: () => unknown,
  );
}

/// One entry in the signed-in user's notifications.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.caseId,
    this.disputeId,
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final DateTime createdAt;

  /// The API's `opened`; every other status is unread.
  final bool isRead;

  /// The case's path id, from `data`.
  final String? caseId;

  /// From `data`; sent with `dispute.rejected`.
  final String? disputeId;

  NotificationTarget get target {
    final caseId = this.caseId;
    if (caseId == null || category == NotificationCategory.unknown) {
      return const NoTarget();
    }
    final disputeId = this.disputeId;
    return switch (category) {
      NotificationCategory.pendingInformation => ChatTarget(caseId),
      NotificationCategory.disputeRejected when disputeId != null =>
        DisputeTarget(caseId: caseId, disputeId: disputeId),
      _ => CaseTarget(caseId),
    };
  }

  AppNotification markRead() => AppNotification(
    id: id,
    category: category,
    title: title,
    body: body,
    createdAt: createdAt,
    isRead: true,
    caseId: caseId,
    disputeId: disputeId,
  );

  @override
  List<Object?> get props => [
    id,
    category,
    title,
    body,
    createdAt,
    isRead,
    caseId,
    disputeId,
  ];
}
