import 'package:flutter_test/flutter_test.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/app_notification.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/notification_target.dart';

AppNotification _item(
  NotificationCategory category, {
  String? caseId = 'case-1',
  String? disputeId,
}) => AppNotification(
  id: 'n-1',
  category: category,
  title: 'Title',
  body: 'Body',
  createdAt: DateTime.utc(2026, 11, 28),
  caseId: caseId,
  disputeId: disputeId,
);

void main() {
  test('case updates open the case', () {
    for (final category in [
      NotificationCategory.paymentValidated,
      NotificationCategory.disputed,
      NotificationCategory.assigned,
      NotificationCategory.accepted,
      NotificationCategory.underReview,
      NotificationCategory.closed,
      NotificationCategory.suspended,
    ]) {
      expect(_item(category).target, const CaseTarget('case-1'));
    }
  });

  test('a request for information opens the chat', () {
    expect(
      _item(NotificationCategory.pendingInformation).target,
      const ChatTarget('case-1'),
    );
  });

  test('a rejected dispute opens the dispute, or the case without its id', () {
    expect(
      _item(NotificationCategory.disputeRejected, disputeId: 'd-1').target,
      const DisputeTarget(caseId: 'case-1', disputeId: 'd-1'),
    );
    expect(
      _item(NotificationCategory.disputeRejected).target,
      const CaseTarget('case-1'),
    );
  });

  test('no case, or an unknown category, opens nothing', () {
    expect(
      _item(NotificationCategory.assigned, caseId: null).target,
      const NoTarget(),
    );
    expect(_item(NotificationCategory.unknown).target, const NoTarget());
  });

  test('markRead keeps the links', () {
    final read = _item(
      NotificationCategory.disputeRejected,
      disputeId: 'd-1',
    ).markRead();

    expect(read.isRead, isTrue);
    expect(read.disputeId, 'd-1');
    expect(read.caseId, 'case-1');
  });
}
