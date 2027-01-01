import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_movie_app/services/api_service.dart';

/// Answers every request from [handler]. A null body means HTTP 401.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  FutureOr<Object?> Function(String path) handler;

  /// Every request received, for tests that check what was sent.
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final body = await handler(options.path);
    return ResponseBody.fromString(
      jsonEncode(body ?? {}),
      body == null ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiService fakeApi(FutureOr<Object?> Function(String path) handler) =>
    apiFor(FakeAdapter(handler));

/// An [ApiService] on [adapter], to inspect [FakeAdapter.requests] later.
ApiService apiFor(FakeAdapter adapter) =>
    ApiService(dio: Dio()..httpClientAdapter = adapter);

/// Successful, mostly empty answers for every read.
Object? okResponse(String path) {
  if (path.endsWith('/similar') ||
      path.startsWith('/movie/now_playing') ||
      path.startsWith('/movie/popular') ||
      path.endsWith('/movies')) {
    return {'results': []};
  }
  if (path.startsWith('/movie/')) {
    final id = int.parse(path.split('/').last);
    return {'id': id, 'title': 'Movie $id'};
  }
  return {'id': 1, 'username': 'tester'};
}
