/// Coarse classes of failure. Controllers branch on these; [AppFailure.code] carries the server code when there is one.
enum FailureKind {
  network,
  timeout,
  cancelled,
  validation,
  unauthorized,
  sessionEnded,
  reauthenticationRequired,
  forbidden,
  notFound,
  conflict,
  locked,
  rateLimited,
  maintenance,
  serviceUnavailable,
  server,
  malformedResponse,
  configuration,
  unknown,
}

/// The only error type the business layer sees.
///
/// [message] is English and safe to display. Localise by [kind] once the app has a localisation layer.
class AppFailure implements Exception {
  const AppFailure({
    required this.kind,
    required this.message,
    this.statusCode,
    this.code,
    this.requestId,
    this.fields = const {},
    this.retryAfter,
    this.uncertain = false,
    this.details = const {},
  });

  /// The response did not have the expected shape. [context] names the endpoint, never the payload.
  factory AppFailure.malformed(String context) => AppFailure(
    kind: FailureKind.malformedResponse,
    message: 'The server sent an unexpected response ($context).',
  );

  final FailureKind kind;
  final String message;
  final int? statusCode;

  /// The server's error code (`ErrorCode` or `code`), kept as sent so screens can branch on it.
  final String? code;

  /// `X-Request-Id`: what the user quotes to support.
  final String? requestId;

  /// Field name to message, for validation failures.
  final Map<String, String> fields;

  /// Set when the server asked for a pause (HTTP 429 `Retry-After`).
  final Duration? retryAfter;

  /// True when the outcome of a request is unknown: the connection failed or timed out after it was sent. Sensitive,
  /// non-idempotent operations must not be repeated automatically in that state.
  final bool uncertain;

  /// The scalar entries of `errorDetails` / `details` (for example `attemptsLeft`, `unlockAt`), as sent.
  final Map<String, Object?> details;

  /// `errorDetails.attemptsLeft`: how many more tries before a lock (sign-in codes, password checks).
  int? get attemptsLeft => switch (details['attemptsLeft']) {
    final int value => value,
    final num value => value.toInt(),
    final String value => int.tryParse(value),
    _ => null,
  };

  /// `errorDetails.unlockAt`: when a lock ends, in UTC.
  DateTime? get unlockAt => switch (details['unlockAt']) {
    final String value => DateTime.tryParse(value)?.toUtc(),
    _ => null,
  };

  /// Worth offering a manual retry or showing an offline state.
  bool get isTransient =>
      kind == FailureKind.network ||
      kind == FailureKind.timeout ||
      kind == FailureKind.rateLimited ||
      kind == FailureKind.server ||
      kind == FailureKind.serviceUnavailable;

  @override
  String toString() =>
      'AppFailure(${kind.name}, status: $statusCode, code: $code)';
}
