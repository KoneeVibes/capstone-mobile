import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_pagination.dart';
import '../../domain/entities/app_notification.dart';
import '../models/app_notification_model.dart';

/// `GET /notification`, `GET /notification/{id}` and
/// `PATCH /notification/mark-as-opened`. Throws; the repository converts.
abstract class NotificationsRemoteDataSource {
  Future<List<AppNotification>> fetchNotifications();

  /// Reading one is what marks it opened.
  Future<AppNotification> fetchNotification(String id);

  Future<void> markAllRead();
}

class NotificationsRemoteDataSourceImpl
    implements NotificationsRemoteDataSource {
  const NotificationsRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  @override
  Future<List<AppNotification>> fetchNotifications() =>
      _client.getAllPages<AppNotification>(
        ApiEndpoints.notifications,
        AppNotificationModel.listFromJson,
      );

  @override
  Future<AppNotification> fetchNotification(String id) async {
    final response = await _client.get<AppNotification>(
      ApiEndpoints.notificationById(id),
      decoder: (data) => AppNotificationModel.fromJson(
        data is Map<String, dynamic> ? data : const {},
      ),
    );
    return response.data;
  }

  /// The answer's counts aren't needed (and `modifiedCount` is off, 30 Nov).
  @override
  Future<void> markAllRead() async {
    await _client.patch<void>(
      ApiEndpoints.notificationsMarkAllOpened,
      decoder: (_) {},
    );
  }
}
