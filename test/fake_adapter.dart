import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_movie_app/services/api_service.dart';

/// Answers every request from [handler]. A null body means HTTP 401.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  FutureOr<Object?> Function(String path) handler;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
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
    ApiService(dio: Dio()..httpClientAdapter = FakeAdapter(handler));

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
