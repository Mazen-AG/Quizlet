/// The app's own exception types. The error-mapping interceptor turns Dio
/// errors and Open Trivia DB response codes into one of these, so the rest of
/// the app only ever deals with friendly messages.
sealed class AppException implements Exception {
  const AppException(this.message, {this.retryable = false});

  /// A message that can be shown to the player as is.
  final String message;

  /// Whether the retry interceptor may try the request again.
  final bool retryable;

  @override
  String toString() => '$runtimeType: $message';
}

/// No connection at all. Not retried: the repository falls back to the cache.
class OfflineException extends AppException {
  const OfflineException([
    super.message = 'You are offline. Playing from saved questions.',
  ]);
}

class TimeoutAppException extends AppException {
  const TimeoutAppException([
    super.message = 'The trivia server took too long to answer.',
  ]) : super(retryable: true);
}

class ServerException extends AppException {
  const ServerException([
    super.message = 'The trivia server had a problem. Try again shortly.',
  ]) : super(retryable: true);
}

/// HTTP 429 or Open Trivia DB response code 5.
class RateLimitException extends AppException {
  const RateLimitException([
    super.message = 'Too many requests. Wait a few seconds and try again.',
  ]) : super(retryable: true);
}

/// Response code 1: not enough questions for the chosen filters.
class NoResultsException extends AppException {
  const NoResultsException([
    super.message =
        'There are not enough questions for those settings. '
        'Choose fewer questions or a different category.',
  ]);
}

/// Response code 2: a query parameter was not valid.
class InvalidParameterException extends AppException {
  const InvalidParameterException([
    super.message = 'The game settings were not accepted by the server.',
  ]);
}

/// Response codes 3 and 4 when the token interceptor could not recover.
class TokenException extends AppException {
  const TokenException([
    super.message = 'Could not start a new question session. Try again.',
  ]);
}

/// Offline and nothing has been cached for that category yet.
class NoCachedQuestionsException extends AppException {
  const NoCachedQuestionsException([
    super.message =
        'You are offline and no questions are saved for this category yet. '
        'Play online once, or play a question pack.',
  ]);
}

/// Firebase is not configured or not reachable.
class CloudUnavailableException extends AppException {
  const CloudUnavailableException([
    super.message = 'Online features are not available right now.',
  ]);
}

class AuthException extends AppException {
  const AuthException(super.message);
}

class ValidationException extends AppException {
  const ValidationException(super.message);
}

class UnknownAppException extends AppException {
  const UnknownAppException([
    super.message = 'Something went wrong. Please try again.',
  ]);
}
