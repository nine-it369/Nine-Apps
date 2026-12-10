import 'package:dio/dio.dart';

import '../utils/error_sanitizer.dart';
import 'exceptions.dart';
import 'failures.dart';

/// Single entry point for turning any data-layer error into a domain
/// [Failure] with a friendly message (Agents.md §3.8, code-layering.md §4).
///
/// Messages from known exceptions are sanitized; unknown errors never forward
/// their `toString()` to the user and always use [fallback].
Failure mapExceptionToFailure(
  Object error, {
  String fallback = ErrorSanitizer.defaultFallback,
}) {
  final cause = error is DioException ? (error.error ?? error) : error;

  if (cause is FeatureUnavailableException) {
    return FeatureUnavailableFailure(cause.message);
  }
  if (cause is NetworkException) {
    return NetworkFailure(ErrorSanitizer.sanitize(cause.message, fallback: fallback));
  }
  if (cause is ServerException) {
    return ServerFailure(
      ErrorSanitizer.sanitize(cause.message, fallback: fallback),
      cause.statusCode,
    );
  }
  if (cause is DioException) {
    return ServerFailure(ErrorSanitizer.sanitize(cause.message, fallback: fallback));
  }
  return ServerFailure(fallback);
}
