import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_pagination.dart';
import '../../domain/entities/app_notification.dart';
import '../models/app_notification_model.dart';

/// `GET /notification` and `GET /notification/{id}`. Throws; the repository
/// converts.
abstract class NotificationsRemoteDataSource {
  Future<List<AppNotification>> fetchNotifications();

  Future<void> markRead(String id);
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

  /// Reading one is what marks it opened; the record itself isn't needed.
  @override
  Future<void> markRead(String id) async {
    await _client.get<void>(ApiEndpoints.notificationById(id), decoder: (_) {});
  }
}
