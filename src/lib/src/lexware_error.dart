import 'package:ar_rest_api_client/ar_rest_api_client.dart';

/// One problem reported by the Lexware Office API.
final class LexwareIssue {
  /// Creates an issue.
  const new({this.field, this.message, this.violation});

  /// Field the issue refers to, for example `address.countryCode`.
  final String? field;

  /// Message or i18n key from the API.
  final String? message;

  /// Violation type, for example `NOTNULL` or `missing_entity`.
  final String? violation;

  @override
  String toString() => [?violation, ?field, ?message].join(' ');
}

/// Error body of the Lexware Office API, regular or legacy format.
///
/// Regular: `{"status", "error", "path", "traceId", "message", "details":
/// [{"violation", "field", "message"}]}`. Legacy: `{"requestId",
/// "IssueList": [{"i18nKey", "source", "type"}]}`.
final class LexwareApiError {
  /// Creates an error description.
  const new({this.message, this.traceId, this.issues = const []});

  /// Parses a response body, or returns `null` if it is not an error body.
  static LexwareApiError? tryParse(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final details = json['details'];
    final legacy = json['IssueList'];
    if (details == null && legacy == null && json['message'] == null) {
      return null;
    }
    return LexwareApiError(
      message: json['message'] as String? ?? json['error'] as String?,
      traceId: json['traceId'] as String? ?? json['requestId'] as String?,
      issues: [
        if (details is List)
          for (final d in details.whereType<Map<String, dynamic>>())
            LexwareIssue(
              field: d['field'] as String?,
              message: d['message'] as String?,
              violation: d['violation'] as String?,
            ),
        if (legacy is List)
          for (final d in legacy.whereType<Map<String, dynamic>>())
            LexwareIssue(
              field: d['source'] as String?,
              message: d['i18nKey'] as String?,
              violation: d['type'] as String?,
            ),
      ],
    );
  }

  /// Summary message.
  final String? message;

  /// Trace or request id for Lexware support.
  final String? traceId;

  /// Field-level problems.
  final List<LexwareIssue> issues;

  @override
  String toString() => [
    ?message,
    if (issues.isNotEmpty) issues.join('; '),
    if (traceId != null) '(trace $traceId)',
  ].join(' ');
}

/// Error of a Lexware Office call.
///
/// [cause] is the `RestException` of `ar_rest_api_client`; switch over its
/// type (`RestUnauthorizedException`, `RestConflictException`,
/// `RestRateLimitedException`, ...) to decide what to show. Never contains
/// the API key.
final class LexwareException implements Exception {
  /// Creates an exception.
  const new(this.cause, {this.apiError});

  /// The underlying REST error.
  final RestException cause;

  /// Parsed Lexware error body, if any.
  final LexwareApiError? apiError;

  /// HTTP status code, if a response was received.
  int? get statusCode => cause.statusCode;

  /// Whether the resource was changed in the meantime (`409`, optimistic
  /// locking): read it again and retry with the new `version`.
  bool get isConflict => cause is RestConflictException;

  /// Whether the resource does not exist (`404`).
  bool get isNotFound => cause is RestNotFoundException;

  @override
  String toString() => apiError == null
      ? 'LexwareException: $cause'
      : 'LexwareException: $cause - $apiError';
}
