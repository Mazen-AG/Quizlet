import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Answers a request with a status code and a JSON body.
typedef FakeReply = ({int status, Object? body});

/// A Dio adapter that never touches the network. Each request is recorded,
/// and [handler] decides the reply, so tests run without internet.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  final FutureOr<FakeReply> Function(RequestOptions request) handler;
  final requests = <RequestOptions>[];

  List<RequestOptions> requestsTo(String path) =>
      requests.where((request) => request.path == path).toList();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    // Keep a copy: a replayed request can share and change the same map.
    requests.add(
      options.copyWith(
        queryParameters: Map<String, dynamic>.of(options.queryParameters),
      ),
    );
    final reply = await handler(options);
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A body in the shape of the Open Trivia Database question endpoint, with
/// every text encoded like `encode=url3986`.
Map<String, Object> questionsBody(int count, {int responseCode = 0}) => {
  'response_code': responseCode,
  'results': [
    for (var i = 0; i < count; i++)
      {
        'type': 'multiple',
        'difficulty': 'easy',
        'category': Uri.encodeComponent('General Knowledge'),
        'question': Uri.encodeComponent('Question number $i?'),
        'correct_answer': Uri.encodeComponent('Right $i'),
        'incorrect_answers': [
          for (var w = 0; w < 3; w++) Uri.encodeComponent('Wrong $i.$w'),
        ],
      },
  ],
};
