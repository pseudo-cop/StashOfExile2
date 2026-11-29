import 'package:dio/dio.dart';

/// Base URL of the official trade site.
const tradeBaseUrl = 'https://www.pathofexile.com';

/// The User-Agent sent with every trade site request, as GGG asks of tools.
const defaultTradeUserAgent = 'StashOfExile2-Dart/0.1';

/// Creates the [Dio] client for the trade site.
///
/// Rate limiting and retries are added as interceptors by the trade client
/// (Phase 3); the data endpoints used here are not rate limited.
Dio createTradeDio({String userAgent = defaultTradeUserAgent}) => Dio(
  BaseOptions(
    baseUrl: tradeBaseUrl,
    headers: {'User-Agent': userAgent},
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
  ),
);
