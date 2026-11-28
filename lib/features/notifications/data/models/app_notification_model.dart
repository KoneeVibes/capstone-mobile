import 'dart:convert';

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

  /// A push carries the record's fields as FCM strings, so `data` arrives as
  /// JSON text, or flattened onto the push (ADR 0040).
  static AppNotification fromPush(PushMessage push) {
    final fields = push.data;
    return fromJson({
      ...fields,
      'id': fields['id'] ?? fields['_id'] ?? fields['notificationId'],
      'title': fields['title'] ?? push.title,
      'message': fields['message'] ?? push.body,
      'data': {
        'caseId': fields['caseId'],
        'disputeId': fields['disputeId'],
        ..._links(fields['data']),
      },
    });
  }

  static Map<String, dynamic> _links(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is! String) return const {};
    try {
      final decoded = jsonDecode(data);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }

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
