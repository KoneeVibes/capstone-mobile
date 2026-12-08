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
    // As sent on 8 Dec 2026 (Android), category included.
    const push = PushMessage(
      data: {
        'caseId': '7e3818a4',
        'notificationId': '31813c57',
        'category': 'case.pending-information',
      },
      title: 'Additional Information Required',
      body: 'Further information is required to proceed with your case',
    );

    test('reads the record id, the case, the category and the text', () {
      final item = AppNotificationModel.fromPush(push);

      expect(item.id, '31813c57');
      expect(item.caseId, '7e3818a4');
      expect(item.category, NotificationCategory.pendingInformation);
      expect(item.title, 'Additional Information Required');
      expect(item.body, startsWith('Further information'));
      expect(item.isRead, isFalse);
    });

    test('a rejected dispute names its dispute', () {
      final item = AppNotificationModel.fromPush(
        const PushMessage(
          data: {
            'caseId': '0219cf66',
            'disputeId': '622b93b6',
            'category': 'dispute.rejected',
          },
          title: 'Dispute Rejected',
        ),
      );

      expect(item.category, NotificationCategory.disputeRejected);
      expect(item.caseId, '0219cf66');
      expect(item.disputeId, '622b93b6');
    });

    test('a category this build does not know stays unknown', () {
      final item = AppNotificationModel.fromPush(
        const PushMessage(
          data: {'caseId': '7e3818a4', 'category': 'case.archived'},
          title: 'Archived',
        ),
      );

      expect(item.category, NotificationCategory.unknown);
    });

    test('a push without ids leaves nothing to fetch or open', () {
      final item = AppNotificationModel.fromPush(
        const PushMessage(data: {}, title: 'Hello'),
      );

      expect(item.id, isEmpty);
      expect(item.caseId, isNull);
      expect(item.category, NotificationCategory.unknown);
    });
  });
}
