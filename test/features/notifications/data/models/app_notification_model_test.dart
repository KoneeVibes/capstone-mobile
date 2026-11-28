import 'package:flutter_test/flutter_test.dart';
import 'package:propertyintelmobileapp/core/utils/push_messaging.dart';
import 'package:propertyintelmobileapp/features/notifications/data/models/app_notification_model.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/app_notification.dart';

// Trimmed from the live list for the QA client, 28 Nov 2026.
Map<String, dynamic> _record({
  String id = '06ff8c34',
  String category = 'dispute.rejected',
  String status = 'pending',
  Object? data = const {'caseId': '0219cf66', 'disputeId': '622b93b6'},
}) => {
  'id': id,
  'recipient': 'Qa Throwaway',
  'title': 'Dispute Rejected',
  'message': 'A dispute raised against case - PI-DU2964LK has been rejected',
  'data': data,
  'category': category,
  'status': status,
  'createdAt': '2026-11-28T07:24:20.940Z',
  'updatedAt': '2026-11-28T07:24:20.940Z',
};

void main() {
  test('decodes a live record', () {
    final item = AppNotificationModel.fromJson(_record());

    expect(item.id, '06ff8c34');
    expect(item.category, NotificationCategory.disputeRejected);
    expect(item.title, 'Dispute Rejected');
    expect(item.body, startsWith('A dispute raised'));
    expect(item.caseId, '0219cf66');
    expect(item.disputeId, '622b93b6');
    expect(item.createdAt, DateTime.utc(2026, 11, 28, 7, 24, 20, 940));
    expect(item.isRead, isFalse);
  });

  test('only opened is read', () {
    for (final status in ['pending', 'sent', 'failed', 'partial']) {
      expect(
        AppNotificationModel.fromJson(_record(status: status)).isRead,
        isFalse,
      );
    }
    expect(
      AppNotificationModel.fromJson(_record(status: 'opened')).isRead,
      isTrue,
    );
  });

  test('maps every documented category, and anything else to unknown', () {
    for (final category in NotificationCategory.values) {
      if (category == NotificationCategory.unknown) continue;
      expect(
        AppNotificationModel.fromJson(
          _record(category: category.apiValue),
        ).category,
        category,
      );
    }
    expect(
      AppNotificationModel.fromJson(
        _record(category: 'case.archived'),
      ).category,
      NotificationCategory.unknown,
    );
  });

  test('a missing data object leaves nothing to open', () {
    final item = AppNotificationModel.fromJson(_record(data: null));

    expect(item.caseId, isNull);
    expect(item.disputeId, isNull);
  });

  test('the list drops rows without an id', () {
    final items = AppNotificationModel.listFromJson([
      _record(),
      _record(id: ''),
      'not a record',
    ]);

    expect(items.map((item) => item.id), ['06ff8c34']);
  });

  group('fromPush', () {
    test('reads the record from a push whose data is JSON text', () {
      final item = AppNotificationModel.fromPush(
        const PushMessage(
          data: {
            'id': '06ff8c34',
            'category': 'dispute.rejected',
            'title': 'Dispute Rejected',
            'message': 'A dispute raised against case - PI-DU2964LK',
            'data': '{"caseId":"0219cf66","disputeId":"622b93b6"}',
          },
        ),
      );

      expect(item.id, '06ff8c34');
      expect(item.category, NotificationCategory.disputeRejected);
      expect(item.title, 'Dispute Rejected');
      expect(item.caseId, '0219cf66');
      expect(item.disputeId, '622b93b6');
      expect(item.isRead, isFalse);
    });

    test('reads links flattened onto the push, and the system title', () {
      final item = AppNotificationModel.fromPush(
        const PushMessage(
          data: {
            'notificationId': 'n-1',
            'category': 'case.assigned',
            'caseId': 'case-1',
          },
          title: 'Case Assigned',
          body: 'PI-1 is yours',
        ),
      );

      expect(item.id, 'n-1');
      expect(item.caseId, 'case-1');
      expect(item.title, 'Case Assigned');
      expect(item.body, 'PI-1 is yours');
    });

    test('broken data JSON leaves the push with nothing to open', () {
      final item = AppNotificationModel.fromPush(
        const PushMessage(
          data: {'id': 'n-2', 'category': 'case.closed', 'data': '{oops'},
        ),
      );

      expect(item.id, 'n-2');
      expect(item.caseId, isNull);
    });
  });
}
