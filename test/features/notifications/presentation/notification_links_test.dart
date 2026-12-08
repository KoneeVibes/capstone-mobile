import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/app_notification.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/notification_target.dart';
import 'package:propertyintelmobileapp/features/notifications/presentation/notification_links.dart';

class MockGoRouter extends Mock implements GoRouter {}

void main() {
  late MockGoRouter router;

  const links = NotificationLinks(
    caseDetail: 'caseDetail',
    chat: 'chat',
    dispute: 'dispute',
  );

  setUp(() {
    router = MockGoRouter();
    when(
      () => router.pushNamed<Object?>(
        any(),
        pathParameters: any(named: 'pathParameters'),
      ),
    ).thenAnswer((_) async => null);
  });

  test('a case goes to its detail in the Cases tab', () {
    openNotificationTarget(router, const CaseTarget('c-1'), links);

    verify(
      () => router.goNamed('caseDetail', pathParameters: {'caseId': 'c-1'}),
    ).called(1);
  });

  test('chat and dispute are pushed over the current screen', () {
    openNotificationTarget(router, const ChatTarget('c-1'), links);
    openNotificationTarget(
      router,
      const DisputeTarget(caseId: 'c-1', disputeId: 'd-1'),
      links,
    );

    verify(
      () =>
          router.pushNamed<Object?>('chat', pathParameters: {'caseId': 'c-1'}),
    ).called(1);
    verify(
      () => router.pushNamed<Object?>(
        'dispute',
        pathParameters: {'caseId': 'c-1', 'disputeId': 'd-1'},
      ),
    ).called(1);
  });

  test('nothing to open goes nowhere', () {
    openNotificationTarget(router, const NoTarget(), links);

    verifyZeroInteractions(router);
  });

  group('pushTarget', () {
    AppNotification push(NotificationCategory category) => AppNotification(
      id: 'n-1',
      category: category,
      title: 'Additional Information Required',
      body: '',
      createdAt: DateTime.utc(2026, 11, 30),
      caseId: 'c-1',
    );

    test("follows the fetched record's category", () {
      expect(
        pushTarget(push(NotificationCategory.pendingInformation)),
        const ChatTarget('c-1'),
      );
    });

    test('opens the case when the category is unknown or unread', () {
      expect(
        pushTarget(push(NotificationCategory.unknown)),
        const CaseTarget('c-1'),
      );
    });
  });

  group('pushOpensItself', () {
    AppNotification push({
      required NotificationCategory category,
      String? caseId = 'c-1',
      String? disputeId,
    }) => AppNotification(
      id: 'n-1',
      category: category,
      title: 'Additional Information Required',
      body: '',
      createdAt: DateTime.utc(2026, 12, 8),
      caseId: caseId,
      disputeId: disputeId,
    );

    test('a known category with its case needs no record', () {
      expect(
        pushOpensItself(
          push(category: NotificationCategory.pendingInformation),
        ),
        isTrue,
      );
    });

    test('a category this build does not know waits for the record', () {
      expect(
        pushOpensItself(push(category: NotificationCategory.unknown)),
        isFalse,
      );
    });

    test('without a case there is nothing to open', () {
      expect(
        pushOpensItself(
          push(category: NotificationCategory.accepted, caseId: null),
        ),
        isFalse,
      );
    });

    test('a rejected dispute waits unless the push names the dispute', () {
      expect(
        pushOpensItself(push(category: NotificationCategory.disputeRejected)),
        isFalse,
      );
      expect(
        pushOpensItself(
          push(
            category: NotificationCategory.disputeRejected,
            disputeId: 'd-1',
          ),
        ),
        isTrue,
      );
    });
  });
}
