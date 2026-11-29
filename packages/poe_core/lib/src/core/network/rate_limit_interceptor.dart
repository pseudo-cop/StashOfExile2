import 'package:dio/dio.dart';
import 'package:poe_core/src/core/network/rate_limiter.dart';
import 'package:poe_core/src/core/network/trade_rate_limited_exception.dart';

/// Applies the trade site's rate limits to search and fetch requests.
///
/// Each policy has its own [RateLimiter], keyed by the request path. A
/// request waits for its turn up to [maxWait]; a longer wait (a lockout, a
/// `Retry-After`) fails at once with [TradeRateLimitedException] instead of
/// stalling the price check. Responses update the limiter from their
/// `X-Rate-Limit-*` headers, and a 429 blocks the policy for `Retry-After`.
class RateLimitInterceptor extends Interceptor {
  /// Creates the interceptor. [limiterFor] creates a policy's limiter; the
  /// default starts from the limits observed on the live site.
  new({
    this.maxWait = const Duration(seconds: 5),
    RateLimiter Function(String policy)? limiterFor,
  }) : _limiterFor = limiterFor ?? defaultLimiter;

  /// The longest a request may wait for its turn.
  final Duration maxWait;

  final RateLimiter Function(String policy) _limiterFor;
  final _limiters = <String, RateLimiter>{};

  /// The limits seen on the live site (2026-11-29), used until the site
  /// reports its own in the first response.
  static RateLimiter defaultLimiter(String policy) => RateLimiter(
    policy,
    initialRules: RateLimitRule.parseAll(
      policy == 'search'
          ? '5:10:60,15:60:300,30:300:1800'
          : '12:4:10,16:12:300,50:300:300',
    ),
  );

  /// The limiter for a policy, such as `search` or `fetch`.
  RateLimiter limiter(String policy) =>
      _limiters.putIfAbsent(policy, () => _limiterFor(policy));

  /// The policy of a request path, or null for paths without limits.
  static String? policyOf(String path) => switch (path) {
    _ when path.startsWith('/api/trade2/search') => 'search',
    _ when path.startsWith('/api/trade2/fetch') => 'fetch',
    _ => null,
  };

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final policy = policyOf(options.path);
    if (policy == null) return handler.next(options);
    final policyLimiter = limiter(policy);

    final wait = policyLimiter.waitTime();
    if (wait > maxWait) {
      return handler.reject(
        DioException(
          requestOptions: options,
          error: TradeRateLimitedException(
            'The trade site $policy limit needs a ${wait.inSeconds} s pause',
            retryAfter: wait,
          ),
        ),
      );
    }
    await policyLimiter.acquire();
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _apply(response.requestOptions.path, response.headers);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final response = err.response;
    final policy = policyOf(err.requestOptions.path);
    if (response == null || policy == null) return handler.next(err);

    _apply(err.requestOptions.path, response.headers);
    if (response.statusCode == 429) {
      final seconds = int.tryParse(response.headers.value('retry-after') ?? '');
      final retryAfter = Duration(seconds: seconds ?? 60);
      limiter(policy).retryAfter(retryAfter);
      return handler.reject(
        err.copyWith(
          error: TradeRateLimitedException(
            'The trade site answered 429 for $policy',
            retryAfter: retryAfter,
          ),
        ),
      );
    }
    handler.next(err);
  }

  void _apply(String path, Headers headers) {
    final policy = policyOf(path);
    if (policy == null) return;
    final ruleNames = headers.value('x-rate-limit-rules');
    if (ruleNames == null) return;
    final rules = <RateLimitRule>[];
    final states = <RateLimitState>[];
    for (final name in ruleNames.split(',').map((n) => n.trim())) {
      if (headers.value('x-rate-limit-$name') case final value?) {
        rules.addAll(RateLimitRule.parseAll(value));
      }
      if (headers.value('x-rate-limit-$name-state') case final value?) {
        states.addAll(RateLimitState.parseAll(value));
      }
    }
    limiter(policy).update(rules: rules, states: states);
  }
}
