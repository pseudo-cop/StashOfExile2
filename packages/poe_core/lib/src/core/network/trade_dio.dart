import 'package:dio/dio.dart';
import 'package:poe_core/src/core/network/rate_limit_interceptor.dart';

/// Base URL of the official trade site.
const tradeBaseUrl = 'https://www.pathofexile.com';

/// The User-Agent sent with every trade site request, as GGG asks of tools.
const defaultTradeUserAgent = 'StashOfExile2-Dart/0.1.0';

/// Creates the [Dio] client for the trade site.
///
/// Search and fetch requests go through a [RateLimitInterceptor]; the data
/// endpoints are not rate limited.
Dio createTradeDio({
  String userAgent = defaultTradeUserAgent,
  RateLimitInterceptor? rateLimits,
}) => Dio(
  BaseOptions(
    baseUrl: tradeBaseUrl,
    headers: {'User-Agent': userAgent},
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
  ),
)..interceptors.add(rateLimits ?? RateLimitInterceptor());
