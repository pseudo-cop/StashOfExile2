import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Reads `test/fixtures/trade_data/<name>.json`: small excerpts of real
/// `/api/trade2/data/*` responses.
String tradeDataJson(String name) =>
    File('test/fixtures/trade_data/$name.json').readAsStringSync();

/// Decodes [tradeDataJson].
Map<String, dynamic> tradeDataMap(String name) =>
    jsonDecode(tradeDataJson(name)) as Map<String, dynamic>;

/// A Dio adapter that answers from [respond] instead of the network, and
/// records every requested path.
class FakeHttpAdapter implements HttpClientAdapter {
  /// Creates the adapter. [respond] returns the status and body for a path.
  new(this.respond);

  /// Answers a request path with `(status, body)`.
  final (int, String) Function(String path) respond;

  /// Every requested path, in order.
  final requests = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.path);
    final (status, body) = respond(options.path);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A [Dio] whose requests go to [adapter].
Dio fakeDio(FakeHttpAdapter adapter) =>
    Dio(BaseOptions(baseUrl: 'https://trade.test'))
      ..httpClientAdapter = adapter;
