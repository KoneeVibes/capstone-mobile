import 'package:equatable/equatable.dart';
import 'package:go_router/go_router.dart';

import '../domain/entities/app_notification.dart';
import '../domain/entities/notification_target.dart';

/// One role's routes a notification can open; the router passes them in.
class NotificationLinks extends Equatable {
  const NotificationLinks({
    required this.caseDetail,
    required this.chat,
    required this.dispute,
  });

  /// The case detail, inside the role's Cases tab. Takes `caseId`.
  final String caseDetail;

  /// The case conversation. Takes `caseId`.
  final String chat;

  /// One dispute. Takes `caseId` and `disputeId`.
  final String dispute;

  @override
  List<Object?> get props => [caseDetail, chat, dispute];
}

/// Opens [target], from the list or from a push (ADR 0039, 0040).
void openNotificationTarget(
  GoRouter router,
  NotificationTarget target,
  NotificationLinks links,
) {
  switch (target) {
    // Case detail lives in the Cases tab: go there rather than push a second
    // shell over the current screen.
    case CaseTarget(:final caseId):
      router.goNamed(links.caseDetail, pathParameters: {'caseId': caseId});
    case ChatTarget(:final caseId):
      router.pushNamed(links.chat, pathParameters: {'caseId': caseId});
    case DisputeTarget(:final caseId, :final disputeId):
      router.pushNamed(
        links.dispute,
        pathParameters: {'caseId': caseId, 'disputeId': disputeId},
      );
    case NoTarget():
      break;
  }
}

/// A push carries only `caseId` (wire, 28 Nov 2026), so the record comes from
/// the list: the newest for that case, which the push announced.
AppNotification resolvePush(AppNotification push, List<AppNotification> list) {
  if (push.id.isNotEmpty || push.caseId == null) return push;
  for (final item in list) {
    if (item.caseId == push.caseId) return item;
  }
  return push;
}

/// Where a push opens: its record's target, or its case when the record has
/// none this build knows (an unmatched push, a new category).
NotificationTarget pushTarget(AppNotification push) {
  final target = push.target;
  final caseId = push.caseId;
  return target is NoTarget && caseId != null ? CaseTarget(caseId) : target;
}
