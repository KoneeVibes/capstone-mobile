import 'package:equatable/equatable.dart';

/// Where tapping a notification goes (ADR 0039).
sealed class NotificationTarget extends Equatable {
  const NotificationTarget();

  @override
  List<Object?> get props => [];
}

final class CaseTarget extends NotificationTarget {
  const CaseTarget(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}

/// A request for information is answered in the case conversation.
final class ChatTarget extends NotificationTarget {
  const ChatTarget(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}

final class DisputeTarget extends NotificationTarget {
  const DisputeTarget({required this.caseId, required this.disputeId});

  final String caseId;
  final String disputeId;

  @override
  List<Object?> get props => [caseId, disputeId];
}

/// Nothing to open: no case in `data`, or a category this build doesn't know.
final class NoTarget extends NotificationTarget {
  const NoTarget();
}
