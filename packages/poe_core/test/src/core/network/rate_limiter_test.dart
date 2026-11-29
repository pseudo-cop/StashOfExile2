import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

void main() {
  group('parsing', () {
    test('rules from a live search header', () {
      final rules = RateLimitRule.parseAll('5:10:60,15:60:300,30:300:1800');

      expect(rules.map((r) => r.toString()), [
        '5:10:60',
        '15:60:300',
        '30:300:1800',
      ]);
    });

    test('states, skipping malformed parts', () {
      final states = RateLimitState.parseAll('1:10:0, bad ,3:60:45');

      expect(states.map((s) => (s.hits, s.period.inSeconds)), [
        (1, 10),
        (3, 60),
      ]);
      expect(states.last.restricted, const Duration(seconds: 45));
    });
  });

  group(RateLimiter, () {
    late DateTime now;
    late List<Duration> delays;

    RateLimiter limiter(String rules) => RateLimiter(
      'search',
      initialRules: RateLimitRule.parseAll(rules),
      now: () => now,
      delay: (duration) async {
        delays.add(duration);
        now = now.add(duration);
      },
    );

    setUp(() {
      now = DateTime.utc(2026, 11, 29, 12);
      delays = [];
    });

    test('requests within the limit go at once', () async {
      final l = limiter('3:10:60');

      await l.acquire();
      await l.acquire();
      await l.acquire();

      expect(delays, isEmpty);
    });

    test('the request over the limit waits for the oldest to expire', () async {
      final l = limiter('2:10:60');
      await l.acquire();
      now = now.add(const Duration(seconds: 4));
      await l.acquire();

      await l.acquire();

      expect(delays, [const Duration(seconds: 6)]);
    });

    test('the strictest rule decides', () async {
      final l = limiter('5:10:60,2:60:300');
      await l.acquire();
      await l.acquire();

      expect(l.waitTime(), const Duration(seconds: 60));
    });

    test("the site's count includes requests made elsewhere", () {
      final l = limiter('5:10:60')
        ..update(states: RateLimitState.parseAll('5:10:0'));

      expect(l.waitTime(), const Duration(seconds: 10));
    });

    test('new rules from a response replace the initial ones', () {
      final l = limiter('5:10:60')
        ..update(rules: RateLimitRule.parseAll('1:4:10'));

      expect(l.rules.single.toString(), '1:4:10');
    });

    test('a lockout reported by the site blocks for its duration', () {
      final l = limiter('5:10:60')
        ..update(states: RateLimitState.parseAll('6:10:57'));

      expect(l.waitTime(), const Duration(seconds: 57));
    });

    test('Retry-After blocks the policy', () {
      final l = limiter('5:10:60')..retryAfter(const Duration(seconds: 30));

      expect(l.waitTime(), const Duration(seconds: 30));
      now = now.add(const Duration(seconds: 31));
      expect(l.waitTime(), Duration.zero);
    });

    test('concurrent callers are served one at a time, in order', () async {
      final l = limiter('1:10:60');
      final order = <int>[];

      await Future.wait([
        l.acquire().then((_) => order.add(1)),
        l.acquire().then((_) => order.add(2)),
        l.acquire().then((_) => order.add(3)),
      ]);

      expect(order, [1, 2, 3]);
      expect(delays, [
        const Duration(seconds: 10),
        const Duration(seconds: 10),
      ]);
    });
  });
}
