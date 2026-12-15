/// Environment configuration for the app.
///
/// The environment is picked at build time with `--dart-define`:
///
/// ```
/// flutter run --dart-define=ENV=dev     (default)
/// flutter run --dart-define=ENV=prod
/// ```
///
/// Base URLs, timeouts, retry settings and default headers all live here so
/// that no screen, view-model or repository hard-codes them.
class Env {
  const Env({
    required this.name,
    required this.triviaBaseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.maxRetries,
    required this.retryBaseDelay,
    required this.minRequestInterval,
    required this.enableHttpLogging,
    required this.defaultHeaders,
  });

  /// `dev` or `prod`.
  final String name;

  /// Open Trivia Database base URL.
  final String triviaBaseUrl;

  final Duration connectTimeout;
  final Duration receiveTimeout;

  /// How many times the retry interceptor repeats a failed request.
  final int maxRetries;

  /// First backoff delay; it doubles on each retry.
  final Duration retryBaseDelay;

  /// Open Trivia DB allows one request every 5 seconds per IP address, so the
  /// retry interceptor spaces requests at least this far apart.
  final Duration minRequestInterval;

  /// The logging interceptor is only added when this is true (dev builds).
  final bool enableHttpLogging;

  final Map<String, String> defaultHeaders;

  bool get isDev => name == 'dev';

  static const _envName = String.fromEnvironment('ENV', defaultValue: 'dev');
  static const _baseUrlOverride = String.fromEnvironment('TRIVIA_BASE_URL');

  static const dev = Env(
    name: 'dev',
    triviaBaseUrl: 'https://opentdb.com',
    connectTimeout: Duration(seconds: 10),
    receiveTimeout: Duration(seconds: 10),
    maxRetries: 3,
    retryBaseDelay: Duration(milliseconds: 800),
    minRequestInterval: Duration(seconds: 5),
    enableHttpLogging: true,
    defaultHeaders: {'Accept': 'application/json', 'X-App-Env': 'dev'},
  );

  static const prod = Env(
    name: 'prod',
    triviaBaseUrl: 'https://opentdb.com',
    connectTimeout: Duration(seconds: 8),
    receiveTimeout: Duration(seconds: 8),
    maxRetries: 2,
    retryBaseDelay: Duration(seconds: 1),
    minRequestInterval: Duration(seconds: 5),
    enableHttpLogging: false,
    defaultHeaders: {'Accept': 'application/json'},
  );

  /// The environment selected with `--dart-define=ENV=...`.
  static Env get current {
    final base = _envName == 'prod' ? prod : dev;
    if (_baseUrlOverride.isEmpty) return base;
    return base.copyWith(triviaBaseUrl: _baseUrlOverride);
  }

  Env copyWith({
    String? triviaBaseUrl,
    int? maxRetries,
    Duration? retryBaseDelay,
    Duration? minRequestInterval,
    bool? enableHttpLogging,
  }) {
    return Env(
      name: name,
      triviaBaseUrl: triviaBaseUrl ?? this.triviaBaseUrl,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      maxRetries: maxRetries ?? this.maxRetries,
      retryBaseDelay: retryBaseDelay ?? this.retryBaseDelay,
      minRequestInterval: minRequestInterval ?? this.minRequestInterval,
      enableHttpLogging: enableHttpLogging ?? this.enableHttpLogging,
      defaultHeaders: defaultHeaders,
    );
  }
}
