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

/// Where a push opens: its own target, or its case when it has none this
/// build knows (a new category, a record that couldn't be read).
NotificationTarget pushTarget(AppNotification push) {
  final target = push.target;
  final caseId = push.caseId;
  return target is NoTarget && caseId != null ? CaseTarget(caseId) : target;
}

/// Whether [push] carries enough to open without reading its record first
/// (ADR 0041): a category this build knows, its case, and the dispute a
/// rejected dispute needs — [AppNotification.target] would otherwise send
/// that one to the case instead.
bool pushOpensItself(AppNotification push) =>
    push.target is! NoTarget &&
    (push.category != NotificationCategory.disputeRejected ||
        push.disputeId != null);
