/// Typed failure mapped from the canonical API error envelope
/// (`contracts/api/openapi.yaml#/components/schemas/ApiError`).
enum ApiFailureKind {
  validation,
  unauthenticated,
  sessionExpired,
  forbidden,
  notFound,
  conflict,
  staleQuote,
  stockConflict,
  rateLimited,
  paymentPending,
  offline,
  uncertain,
  server,
}

class ApiFailure implements Exception {
  const ApiFailure({
    required this.kind,
    required this.message,
    this.code,
    this.correlationId,
    this.retryAfter,
    this.fieldErrors = const {},
    this.lines = const [],
  });

  final ApiFailureKind kind;
  final String message;
  final String? code;
  final String? correlationId;
  final Duration? retryAfter;
  final Map<String, String> fieldErrors;

  /// Offending lines for stock / availability conflicts (`variantId`, `requested`, `available`).
  final List<Map<String, dynamic>> lines;

  /// Safe reads may be retried automatically; writes only with idempotency.
  bool get isRetryable => switch (kind) {
    ApiFailureKind.offline ||
    ApiFailureKind.rateLimited ||
    ApiFailureKind.server ||
    ApiFailureKind.uncertain => true,
    _ => false,
  };

  /// A write that timed out or lost its response: the outcome is unknown, so
  /// the caller must reuse the same idempotency key rather than submit afresh.
  bool get isUncertainOutcome => kind == ApiFailureKind.uncertain;

  factory ApiFailure.fromEnvelope(
    Map<String, dynamic> json, {
    int? status,
    int? retryAfterHeader,
  }) {
    final error = (json['error'] as Map?)?.cast<String, dynamic>() ?? json;
    final rawCode = error['code'] as String?;
    // The backend sends UPPER_SNAKE codes; the original contract draft used lower_snake. Accept both.
    final code = rawCode?.toLowerCase();
    final kind = switch (code) {
      'validation_failed' => ApiFailureKind.validation,
      'unauthenticated' => ApiFailureKind.unauthenticated,
      'session_expired' => ApiFailureKind.sessionExpired,
      'forbidden' => ApiFailureKind.forbidden,
      'not_found' => ApiFailureKind.notFound,
      'cart_version_conflict' ||
      'conflict' ||
      'illegal_state' ||
      'duplicate_request_mismatch' ||
      'request_in_progress' => ApiFailureKind.conflict,
      'quote_stale' ||
      'quote_expired' ||
      'quote_already_used' => ApiFailureKind.staleQuote,
      'stock_conflict' ||
      'stock_shortage' ||
      'item_unavailable' => ApiFailureKind.stockConflict,
      'rate_limited' => ApiFailureKind.rateLimited,
      'payment_pending' => ApiFailureKind.paymentPending,
      'unavailable' || 'internal' => ApiFailureKind.server,
      _ => switch (status) {
        401 => ApiFailureKind.unauthenticated,
        403 => ApiFailureKind.forbidden,
        404 => ApiFailureKind.notFound,
        409 => ApiFailureKind.conflict,
        429 => ApiFailureKind.rateLimited,
        _ => ApiFailureKind.server,
      },
    };
    final retry = error['retryAfterSeconds'] ?? retryAfterHeader;
    final fields = (error['fields'] as Map?)?.map(
      (key, value) => MapEntry('$key', '$value'),
    );
    return ApiFailure(
      kind: kind,
      code: rawCode,
      message: (error['message'] as String?) ?? 'Something went wrong.',
      correlationId: (error['requestId'] ?? error['correlationId']) as String?,
      retryAfter: retry is int ? Duration(seconds: retry) : null,
      fieldErrors: fields ?? const {},
      lines: ((error['lines'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => m.cast<String, dynamic>())
          .toList(),
    );
  }

  @override
  String toString() => 'ApiFailure($kind, $code, $message)';
}

/// Customer-facing text for any error thrown by the data layer. Never shows type names or stack traces.
String describeError(Object error) {
  if (error is ApiFailure) {
    return switch (error.kind) {
      ApiFailureKind.offline =>
        'We couldn’t reach JIMMY WAX. Check your connection and try again.',
      ApiFailureKind.rateLimited =>
        'Too many attempts. Please wait a moment and try again.',
      _ => error.message,
    };
  }
  if (error is FormatException) return error.message;
  return 'Something went wrong. Please try again.';
}
