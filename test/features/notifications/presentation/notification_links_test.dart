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

  group('a push with only a case id', () {
    // As the backend sent it on 28 Nov 2026: `data: {caseId}` and no id.
    final push = AppNotification(
      id: '',
      category: NotificationCategory.unknown,
      title: 'Additional Information Required',
      body: '',
      createdAt: DateTime.utc(2026, 11, 28),
      caseId: 'c-1',
    );

    AppNotification record(String id, String caseId) => AppNotification(
      id: id,
      category: NotificationCategory.pendingInformation,
      title: 'Additional Information Required',
      body: '',
      createdAt: DateTime.utc(2026, 11, 28),
      caseId: caseId,
    );

    test('takes the newest record for that case', () {
      final resolved = resolvePush(push, [
        record('other', 'c-2'),
        record('newest', 'c-1'),
        record('older', 'c-1'),
      ]);

      expect(resolved.id, 'newest');
      expect(pushTarget(resolved), const ChatTarget('c-1'));
    });

    test('opens the case when no record matches', () {
      final resolved = resolvePush(push, [record('other', 'c-2')]);

      expect(resolved, push);
      expect(pushTarget(resolved), const CaseTarget('c-1'));
    });

    test('a record of a category this build does not know opens its case', () {
      final resolved = resolvePush(push, [
        AppNotification(
          id: 'new',
          category: NotificationCategory.unknown,
          title: 'Conversation Closed',
          body: '',
          createdAt: DateTime.utc(2026, 11, 28),
          caseId: 'c-1',
        ),
      ]);

      expect(pushTarget(resolved), const CaseTarget('c-1'));
    });

    test('a push that names its record is left alone', () {
      final named = record('n-1', 'c-1');

      expect(resolvePush(named, [record('newest', 'c-1')]), named);
    });
  });
}
