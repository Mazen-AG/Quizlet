import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' hide Category;

/// Logs every request, response and error. The Dio client only adds this
/// interceptor when [Env.enableHttpLogging] is true, which is the dev build.
class LoggingInterceptor extends Interceptor {
  LoggingInterceptor({void Function(String line)? log})
    : _log = log ?? ((line) => debugPrint(line));

  final void Function(String line) _log;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra['log_started_at'] = DateTime.now().millisecondsSinceEpoch;
    _log('[HTTP] --> ${options.method} ${_safeUri(options.uri)}');
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final code = response.data is Map ? response.data['response_code'] : null;
    _log(
      '[HTTP] <-- ${response.statusCode} ${_safeUri(response.requestOptions.uri)}'
      '${code == null ? '' : ' response_code=$code'}'
      ' (${_elapsed(response.requestOptions)} ms)',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(
      '[HTTP] xx ${err.type.name} ${_safeUri(err.requestOptions.uri)} '
      '${err.error ?? err.message ?? ''} (${_elapsed(err.requestOptions)} ms)',
    );
    handler.next(err);
  }

  int _elapsed(RequestOptions options) {
    final start = options.extra['log_started_at'] as int?;
    if (start == null) return 0;
    return DateTime.now().millisecondsSinceEpoch - start;
  }

  /// Hides the session token so it does not end up in shared logs.
  String _safeUri(Uri uri) {
    if (!uri.queryParameters.containsKey('token')) return uri.toString();
    final params = Map.of(uri.queryParameters)..['token'] = '***';
    return uri.replace(queryParameters: params).toString();
  }
}
