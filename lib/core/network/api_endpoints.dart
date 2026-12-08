/// Every URL the app talks to.
///
/// The host is compile-time configurable so builds can be pointed at another
/// environment without a code change:
///
/// ```
/// flutter run --dart-define=API_BASE_URL=https://staging.example.com
/// ```
abstract final class ApiEndpoints {
  const ApiEndpoints._();

  static const String host = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://capstone-be-1hri.onrender.com',
  );

  static const String _version = '/api/v1';

  /// Dio's `baseUrl`. Paths below are relative to it.
  static const String baseUrl = '$host$_version';

  // Auth.
  static const String signIn = '/auth/signin';
  static const String signUp = '/auth/signup';
  static const String verifyOtp = '/auth/verify-otp';
  static const String forgotPassword = '/auth/forgot-password';
  static const String signOut = '/auth/signout';

  // Staff.
  static const String staff = '/staff';

  static String staffById(String userId) => '$staff/$userId';

  // Cases. Singular path: the API exposes /case, not /cases.
  static const String cases = '/case';

  static String caseById(String caseId) => '$cases/$caseId';

  /// Send only; the conversation is read off the case itself.
  static String caseMessages(String caseId) => '$cases/$caseId/message';

  static String trackCase(String trackingId) =>
      '$cases/track/${Uri.encodeComponent(trackingId)}';

  // Disputes: raised by a client on a closed case, declined here by staff.
  static const String disputes = '/dispute';

  static String disputeById(String disputeId) => '$disputes/$disputeId';

  static String caseDisputes(String caseId) => '$disputes/case/$caseId';

  // Property search: the priced locations a case can be filed for.
  static const String locations = '/misc/location';

  // The signed-in user's home counts; the shape depends on the role.
  static const String dashboardMetrics = '/dashboard/metrics';

  // Search across cases and users, narrowed with `flag` (`case`, `staff`).
  static const String search = '/search';

  // The signed-in user's saved searches; tracking a case while signed in adds one.
  static const String searchHistory = '$search/history';

  // The signed-in user's own name, phone and avatar; no id in the path.
  static const String profile = '/profile';

  // The signed-in user's notifications. Reading one marks it opened.
  static const String notifications = '/notification';

  static String notificationById(String id) => '$notifications/$id';

  // Marks every one of the user's notifications opened; no body.
  static const String notificationsMarkAllOpened =
      '$notifications/mark-as-opened';

  // Payment: the invoice a new case creates, and the Paystack transaction that
  // settles it.

  /// Accepts the invoice's own id or its case id; both resolve the invoice.
  static String invoiceById(String lookupId) => '/invoice/$lookupId';

  /// Takes the invoice's own id only.
  static String settleInvoice(String invoiceId) => '/invoice/settle/$invoiceId';

  /// Paystack's hosted checkout for an initialised transaction. Not our API.
  static String paystackCheckout(String accessCode) =>
      'https://checkout.paystack.com/${Uri.encodeComponent(accessCode)}';
}
