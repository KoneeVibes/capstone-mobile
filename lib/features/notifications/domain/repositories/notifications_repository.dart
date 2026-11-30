import '../../../../core/utils/result.dart';
import '../entities/app_notification.dart';

/// The signed-in user's notifications, newest first.
abstract class NotificationsRepository {
  Future<Result<List<AppNotification>>> fetchNotifications();

  /// One record by id; reading it marks it `opened` on the server.
  Future<Result<AppNotification>> fetchNotification(String id);

  /// Marks every one of the user's notifications `opened`.
  Future<Result<void>> markAllRead();
}
