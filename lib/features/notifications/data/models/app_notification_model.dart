import '../../../../core/formatting/app_formatters.dart';
import '../../../../core/utils/push_messaging.dart';
import '../../../../shared/extensions/string_extensions.dart';
import '../../domain/entities/app_notification.dart';

/// Wire format for [AppNotification], checked live 28 Nov 2026: `data` holds
/// the case's path id as `caseId`, plus `disputeId` for a dispute.
abstract final class AppNotificationModel {
  const AppNotificationModel._();

  static const String _opened = 'opened';

  static AppNotification fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final links = data is Map<String, dynamic> ? data : const {};
    return AppNotification(
      id: _string(json['id']) ?? _string(json['_id']) ?? '',
      category: NotificationCategory.fromApi(_string(json['category'])),
      title: _string(json['title']) ?? '',
      body: _string(json['message']) ?? '',
      // Required by the spec; the epoch only keeps a broken row on screen.
      createdAt:
          AppFormatters.parseIso(_string(json['createdAt'])) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      isRead: _string(json['status']) == _opened,
      caseId: _string(links['caseId']),
      disputeId: _string(links['disputeId']),
    );
  }

  /// A push carries its record's `data` plus the category (wire, 8 Dec 2026):
  /// `{caseId, notificationId, category}`, the text in `notification`. A
  /// dispute's `data` names `disputeId`, so it is read here too.
  static AppNotification fromPush(PushMessage push) => fromJson({
    'id': push.data['notificationId'],
    'category': push.data['category'],
    'title': push.title,
    'message': push.body,
    'data': {
      'caseId': push.data['caseId'],
      'disputeId': push.data['disputeId'],
    },
  });

  /// The `data` array of the list; a row without an id cannot be opened.
  static List<AppNotification> listFromJson(Object? data) {
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .where((item) => item.id.isNotEmpty)
        .toList();
  }

  static String? _string(Object? value) {
    if (value is! String) return null;
    return value.nullIfBlank;
  }
}
