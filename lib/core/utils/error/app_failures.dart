import 'app_failure.dart';
import 'failure_type.dart';

/// Failures the app declares rather than catches.
///
/// Most failures come from `ErrorHandler.from`, which maps a thrown object.
/// A few conditions are not exceptions at all — navigating to a route that does
/// not exist, for instance — but still have to reach the UI as an [AppFailure]
/// so every error is rendered the same way.
abstract final class AppFailures {
  const AppFailures._();

  static const AppFailure routeNotFound = AppFailure(
    type: FailureType.notFound,
    message: "That screen doesn't exist or has moved.",
  );

  static const AppFailure sessionExpired = AppFailure(
    type: FailureType.unauthorized,
    message: 'Your session has expired. Please sign in again.',
  );

  /// The token named an account type this build cannot route.
  static const AppFailure unsupportedAccount = AppFailure(
    type: FailureType.forbidden,
    message: "This account can't use the mobile app yet.",
  );

  /// `verify-otp` refused the code: wrong (400), or expired or used (409).
  /// The server's wording differs between the two and "OTP not found" reads
  /// as a fault, not a typo.
  static const AppFailure invalidOtp = AppFailure(
    type: FailureType.conflict,
    statusCode: 409,
    message: 'Wrong code, please try again.',
  );

  /// The picker plugin failed, most often because library access was denied.
  ///
  /// A `PlatformException` would otherwise flatten to a generic "Something went
  /// wrong", which tells the user nothing they can act on.
  static const AppFailure mediaPickFailed = AppFailure(
    type: FailureType.unknown,
    message:
        "We couldn't open your photos. Check that Property Intel has "
        'permission, then try again.',
  );

  static const AppFailure unsupportedFileType = AppFailure(
    type: FailureType.validation,
    message: "That file type isn't supported. Choose a JPG or PNG image.",
  );

  static const AppFailure unsupportedDocumentType = AppFailure(
    type: FailureType.validation,
    message:
        "That file type isn't supported. Choose a PDF, Word or image file.",
  );

  static const AppFailure fileTooLarge = AppFailure(
    type: FailureType.validation,
    message: 'That file is too large. Choose one under 10 MB.',
  );

  /// [fileTooLarge] for an upload with a tighter limit than the app's.
  static AppFailure fileTooLargeFor(int maxBytes) => AppFailure(
    type: FailureType.validation,
    message:
        'That file is too large. Choose one under '
        '${maxBytes ~/ (1024 * 1024)} MB.',
  );

  /// A link (document, email address, phone number) could not be handed to
  /// another app.
  ///
  /// Covers a malformed URL and a device with nothing registered for it.
  /// The two read the same to the user and there is nothing different to do
  /// about either, so they share one message.
  static const AppFailure linkNotOpenable = AppFailure(
    type: FailureType.unknown,
    message: "We couldn't open that link. Try again, or use the web app.",
  );

  /// The picker returned an entry with no readable path on disk.
  static const AppFailure fileUnreadable = AppFailure(
    type: FailureType.unknown,
    message: "We couldn't read that file. Try choosing it again.",
  );

  /// The file host refused a document, or it would not render. Not retryable:
  /// asking again gets the same answer. Kept apart from `ErrorHandler`, which
  /// would read the host's 401 as an expired session.
  static const AppFailure documentUnavailable = AppFailure(
    type: FailureType.forbidden,
    message: 'This file could not be loaded.',
  );

  /// A document whose type the app cannot draw — open it outside instead.
  static const AppFailure documentUnsupported = AppFailure(
    type: FailureType.validation,
    message: "This file can't be shown here.",
  );

  /// The user refused notifications, or push couldn't be set up. Nothing
  /// shows it yet; the app works without push.
  static const AppFailure notificationsOff = AppFailure(
    type: FailureType.forbidden,
    message:
        'Notifications are off for Property Intel. You can turn them on in '
        'Settings.',
  );

  /// Firebase gave no installation id, which sign-in needs to register the
  /// device; most often the device is offline.
  static const AppFailure deviceUnregistered = AppFailure(
    type: FailureType.network,
    message:
        "We couldn't set up this device for sign-in. Check your connection "
        'and try again.',
  );
}
