import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:propertyintelmobileapp/core/utils/error/failure_type.dart';
import 'package:propertyintelmobileapp/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:propertyintelmobileapp/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:propertyintelmobileapp/features/notifications/domain/entities/app_notification.dart';

class MockRemote extends Mock implements NotificationsRemoteDataSource {}

void main() {
  late MockRemote remote;
  late NotificationsRepositoryImpl repository;

  setUp(() {
    remote = MockRemote();
    repository = NotificationsRepositoryImpl(remote);
  });

  test('returns the list', () async {
    final item = AppNotification(
      id: 'n-1',
      category: NotificationCategory.assigned,
      title: 'Case Assigned',
      body: 'Body',
      createdAt: DateTime.utc(2026, 11, 28),
    );
    when(() => remote.fetchNotifications()).thenAnswer((_) async => [item]);

    final result = await repository.fetchNotifications();

    expect(result.valueOrNull, [item]);
  });

  test('converts a 404 on fetchNotification into a failure', () async {
    final options = RequestOptions(path: '/notification/n-1');
    when(() => remote.fetchNotification('n-1')).thenThrow(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 404,
          data: {'status': 'fail', 'message': 'Notification not found'},
        ),
      ),
    );

    final result = await repository.fetchNotification('n-1');

    expect(result.failureOrNull?.type, FailureType.notFound);
  });

  test('markAllRead succeeds, and converts a 401 into a failure', () async {
    when(() => remote.markAllRead()).thenAnswer((_) async {});
    expect((await repository.markAllRead()).failureOrNull, isNull);

    final options = RequestOptions(path: '/notification/mark-as-opened');
    when(() => remote.markAllRead()).thenThrow(
      DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 401,
          data: {'status': 'fail', 'message': 'Invalid or expired token'},
        ),
      ),
    );

    expect(
      (await repository.markAllRead()).failureOrNull?.type,
      FailureType.unauthorized,
    );
  });
}
