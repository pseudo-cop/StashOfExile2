import 'dart:async';
import 'dart:math' as math;

import 'package:logging/logging.dart';

/// One trade site rate limit rule, from a header like
/// `X-Rate-Limit-Ip: 5:10:60,15:60:300`: at most [maxHits] requests per
/// [period], or the site locks the client out for [lockout].
class RateLimitRule {
  /// Creates a rule.
  const new(this.maxHits, this.period, this.lockout);

  /// Requests allowed per [period].
  final int maxHits;

  /// The window the hits are counted in.
  final Duration period;

  /// How long the site blocks a client that goes over.
  final Duration lockout;

  /// Parses `hits:seconds:lockoutSeconds,...`. Malformed parts are skipped.
  static List<RateLimitRule> parseAll(String header) => [
    for (final part in header.split(','))
      if (_parts(part) case [final hits, final period, final lockout])
        RateLimitRule(
          hits,
          Duration(seconds: period),
          Duration(seconds: lockout),
        ),
  ];

  @override
  String toString() => '$maxHits:${period.inSeconds}:${lockout.inSeconds}';
}

/// The site's count for one rule, from a header like
/// `X-Rate-Limit-Ip-State: 1:10:0,3:60:0`: [hits] requests in the last
/// [period], and [restricted] left on an active lockout.
class RateLimitState {
  /// Creates a state.
  const new(this.hits, this.period, this.restricted);

  /// Requests the site has counted in [period].
  final int hits;

  /// The window.
  final Duration period;

  /// Time left on a lockout; zero when there is none.
  final Duration restricted;

  /// Parses `hits:seconds:restrictedSeconds,...`.
  static List<RateLimitState> parseAll(String header) => [
    for (final part in header.split(','))
      if (_parts(part) case [final hits, final period, final restricted])
        RateLimitState(
          hits,
          Duration(seconds: period),
          Duration(seconds: restricted),
        ),
  ];
}

List<int>? _parts(String text) {
  final parts = text.trim().split(':').map(int.tryParse).toList();
  if (parts.length != 3 || parts.contains(null)) return null;
  return parts.cast<int>();
}

/// Keeps requests to one trade site policy (such as search or fetch) within
/// its rate limits.
///
/// Requests go one at a time. Before each one, [acquire] waits until every
/// known rule has room, counting both this client's own requests and the
/// counts the site reports (so requests from a browser on the same IP are
/// respected too). The rules and counts are refreshed from each response's
/// headers with [update]. A lockout or `Retry-After` blocks the policy for
/// its whole duration; nothing is retried in a loop.
class RateLimiter {
  /// Creates a limiter for [name], starting with [initialRules] until the
  /// site reports its own. [_now] and [_delay] are injectable for tests.
  new(
    this.name, {
    List<RateLimitRule> initialRules = const [],
    this._now = DateTime.now,
    this._delay = Future<void>.delayed,
  }) : _rules = initialRules;

  /// The policy name, for logs.
  final String name;

  final DateTime Function() _now;
  final Future<void> Function(Duration) _delay;
  List<RateLimitRule> _rules;
  final _hits = <DateTime>[];
  DateTime? _blockedUntil;
  Future<void> _queue = Future.value();

  static final _log = Logger('rate_limit');

  /// The rules in use.
  List<RateLimitRule> get rules => List.unmodifiable(_rules);

  /// When the policy is blocked until, if it is.
  DateTime? get blockedUntil => _blockedUntil;

  /// How long a request made now would have to wait.
  Duration waitTime() {
    final now = _now();
    var wait = Duration.zero;
    if (_blockedUntil case final until? when until.isAfter(now)) {
      wait = until.difference(now);
    }
    for (final rule in _rules) {
      final inWindow = _hits
          .where((hit) => now.difference(hit) < rule.period)
          .toList();
      if (inWindow.length < rule.maxHits) continue;
      // Wait until enough of the oldest hits leave the window.
      final freeing = inWindow[inWindow.length - rule.maxHits];
      final ruleWait = freeing.add(rule.period).difference(now);
      if (ruleWait > wait) wait = ruleWait;
    }
    return wait;
  }

  /// Waits for room under every rule, then records a request. Calls are
  /// served one at a time, in order.
  Future<void> acquire() {
    final turn = _queue.then((_) async {
      final wait = waitTime();
      if (wait > Duration.zero) {
        _log.info(
          '$name: waiting ${wait.inMilliseconds} ms for the rate limit',
        );
        await _delay(wait);
      }
      _hits.add(_now());
      _prune();
    });
    // A failed turn must not block the ones after it.
    _queue = turn.catchError((Object _) {});
    return turn;
  }

  /// Applies a response's rate limit headers: [rules] from
  /// `X-Rate-Limit-<Rule>` and [states] from `X-Rate-Limit-<Rule>-State`.
  void update({List<RateLimitRule>? rules, List<RateLimitState>? states}) {
    if (rules != null && rules.isNotEmpty) _rules = rules;
    if (states == null) return;
    final now = _now();
    for (final state in states) {
      if (state.restricted > Duration.zero) {
        _block(now.add(state.restricted), 'locked out by the site');
      }
      // The site may count more than this client sent (a browser on the
      // same IP). Add the difference as hits made now, so the window is
      // respected; this errs on the safe side.
      final own = _hits
          .where((hit) => now.difference(hit) < state.period)
          .length;
      for (var i = own; i < state.hits; i++) {
        _hits.add(now);
      }
    }
    _prune();
  }

  /// Blocks the policy for [duration], as told by a `Retry-After` header.
  void retryAfter(Duration duration) =>
      _block(_now().add(duration), 'Retry-After ${duration.inSeconds} s');

  void _block(DateTime until, String reason) {
    if (_blockedUntil == null || until.isAfter(_blockedUntil!)) {
      _blockedUntil = until;
      _log.warning('$name: blocked until $until ($reason)');
    }
  }

  void _prune() {
    final longest = _rules.fold(
      Duration.zero,
      (longest, rule) => rule.period > longest ? rule.period : longest,
    );
    final keep = longest > Duration.zero ? longest : const Duration(hours: 6);
    final now = _now();
    _hits.removeWhere((hit) => now.difference(hit) >= keep);
    // Bound memory even under odd rules.
    if (_hits.length > 5000) {
      _hits.removeRange(0, math.max(0, _hits.length - 5000));
    }
  }
}
