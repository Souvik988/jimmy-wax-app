/// Why a phone one-time-code request or verification did not succeed.
enum OtpFailureKind {
  /// The entered code does not match.
  invalidCode,

  /// The code was valid once but has expired.
  expired,

  /// The server throttled sends or verifications.
  rateLimited,

  /// The request never reached the server (offline, timeout).
  network,

  /// Mobile sign-in is not enabled on the backend (no SMS provider).
  unavailable,

  /// Anything else; [OtpFailure.message] carries the server text.
  unknown,
}

class OtpFailure implements Exception {
  const OtpFailure(this.kind, [this.message]);
  final OtpFailureKind kind;
  final String? message;

  @override
  String toString() =>
      'OtpFailure($kind${message == null ? '' : ': $message'})';
}

/// Customer-facing copy for an [OtpFailure]. Never echoes the code.
String otpFailureMessage(OtpFailure failure) => switch (failure.kind) {
  OtpFailureKind.invalidCode =>
    'That code isn’t right. Check the 6 digits and try again.',
  OtpFailureKind.expired => 'That code has expired. Request a new one.',
  OtpFailureKind.rateLimited =>
    'Too many attempts. Please wait a few minutes before trying again.',
  OtpFailureKind.network =>
    'We couldn’t reach JIMMY WAX. Check your connection and try again.',
  OtpFailureKind.unavailable =>
    'Mobile sign-in isn’t available right now. Please use email instead.',
  OtpFailureKind.unknown =>
    failure.message ?? 'Something went wrong. Please try again.',
};

/// "+91 ••••••3210" — only the last four digits of an E.164 number are shown.
String maskPhone(String e164) {
  final digits = e164.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 6) return e164;
  final last4 = digits.substring(digits.length - 4);
  final country = e164.startsWith('+') && digits.length > 10
      ? '+${digits.substring(0, digits.length - 10)} '
      : '';
  return '$country••••••$last4';
}
