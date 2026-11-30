import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:propertyintelmobileapp/core/navigation/app_session.dart';
import 'package:propertyintelmobileapp/core/utils/error/app_failure.dart';
import 'package:propertyintelmobileapp/core/utils/error/failure_type.dart';
import 'package:propertyintelmobileapp/core/utils/result.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/app_notification.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:propertyintelmobileapp/features/notifications/presentation/providers/notifications_provider.dart';

class MockRepository extends Mock implements NotificationsRepository {}

AppNotification _item(String id, {bool isRead = false}) => AppNotification(
  id: id,
  category: NotificationCategory.assigned,
  title: 'Case Assigned',
  body: 'Body',
  createdAt: DateTime.utc(2026, 11, 28),
  isRead: isRead,
  caseId: 'case-$id',
);

void main() {
  late MockRepository repository;

  setUp(() {
    repository = MockRepository();
    when(() => repository.fetchNotification(any())).thenAnswer(
      (invocation) async => Ok(
        _item(invocation.positionalArguments.first as String, isRead: true),
      ),
    );
    when(
      () => repository.markAllRead(),
    ).thenAnswer((_) async => const Ok(null));
  });

  ProviderContainer makeContainer(SessionUser? user) {
    final container = ProviderContainer(
      overrides: [
        sessionProvider.overrideWithValue(user),
        notificationsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    container.listen(hasUnreadNotificationsProvider, (_, _) {});
    return container;
  }

  const client = SessionUser(id: 'user-2', role: AppRole.client);

  test('shows nothing while signed out', () async {
    final container = makeContainer(null);
    await Future<void>.delayed(Duration.zero);

    expect(container.read(notificationsProvider).isLoading, isTrue);
    expect(container.read(hasUnreadNotificationsProvider), isFalse);
    verifyNever(() => repository.fetchNotifications());
  });

  test('the dot shows while anything is unread', () async {
    when(
      () => repository.fetchNotifications(),
    ).thenAnswer((_) async => Ok([_item('a'), _item('b', isRead: true)]));
    final container = makeContainer(client);

    await container.read(notificationsProvider.future);

    expect(container.read(hasUnreadNotificationsProvider), isTrue);
  });

  test(
    'markRead flips that row, tells the server, and clears the dot',
    () async {
      when(
        () => repository.fetchNotifications(),
      ).thenAnswer((_) async => Ok([_item('a'), _item('b', isRead: true)]));
      final container = makeContainer(client);
      await container.read(notificationsProvider.future);

      await container.read(notificationsProvider.notifier).markRead('a');

      expect(container.read(notificationsProvider).value!.first.isRead, isTrue);
      expect(container.read(hasUnreadNotificationsProvider), isFalse);
      verify(() => repository.fetchNotification('a')).called(1);
    },
  );

  test('an already-read row sends nothing', () async {
    when(
      () => repository.fetchNotifications(),
    ).thenAnswer((_) async => Ok([_item('b', isRead: true)]));
    final container = makeContainer(client);
    await container.read(notificationsProvider.future);

    await container.read(notificationsProvider.notifier).markRead('b');

    verifyNever(() => repository.fetchNotification(any()));
  });

  test('a failed receipt leaves the row read until the next load', () async {
    when(
      () => repository.fetchNotifications(),
    ).thenAnswer((_) async => Ok([_item('a')]));
    when(() => repository.fetchNotification('a')).thenAnswer(
      (_) async =>
          const Err(AppFailure(type: FailureType.network, message: 'Offline')),
    );
    final container = makeContainer(client);
    await container.read(notificationsProvider.future);

    await container.read(notificationsProvider.notifier).markRead('a');

    expect(container.read(notificationsProvider).value!.single.isRead, isTrue);
    expect(container.read(notificationsProvider).hasError, isFalse);
  });

  test('refresh re-reads the list', () async {
    when(
      () => repository.fetchNotifications(),
    ).thenAnswer((_) async => Ok([_item('a')]));
    final container = makeContainer(client);
    await container.read(notificationsProvider.future);

    await container.read(notificationsProvider.notifier).refresh();

    verify(() => repository.fetchNotifications()).called(2);
  });

  group('markAllRead', () {
    test('flips every row, sends one call, and clears the dot', () async {
      when(
        () => repository.fetchNotifications(),
      ).thenAnswer((_) async => Ok([_item('a'), _item('b')]));
      final container = makeContainer(client);
      await container.read(notificationsProvider.future);

      final failure = await container
          .read(notificationsProvider.notifier)
          .markAllRead();

      expect(failure, isNull);
      expect(
        container.read(notificationsProvider).value!.every((i) => i.isRead),
        isTrue,
      );
      expect(container.read(hasUnreadNotificationsProvider), isFalse);
      verify(() => repository.markAllRead()).called(1);
    });

    test('sends nothing when everything is already read', () async {
      when(
        () => repository.fetchNotifications(),
      ).thenAnswer((_) async => Ok([_item('a', isRead: true)]));
      final container = makeContainer(client);
      await container.read(notificationsProvider.future);

      await container.read(notificationsProvider.notifier).markAllRead();

      verifyNever(() => repository.markAllRead());
    });

    test('a failure puts the rows back and is returned', () async {
      const offline = AppFailure(type: FailureType.network, message: 'Offline');
      when(
        () => repository.fetchNotifications(),
      ).thenAnswer((_) async => Ok([_item('a'), _item('b', isRead: true)]));
      when(
        () => repository.markAllRead(),
      ).thenAnswer((_) async => const Err(offline));
      final container = makeContainer(client);
      await container.read(notificationsProvider.future);

      final failure = await container
          .read(notificationsProvider.notifier)
          .markAllRead();

      expect(failure, offline);
      expect(container.read(notificationsProvider).value, [
        _item('a'),
        _item('b', isRead: true),
      ]);
      expect(container.read(hasUnreadNotificationsProvider), isTrue);
    });
  });
}
