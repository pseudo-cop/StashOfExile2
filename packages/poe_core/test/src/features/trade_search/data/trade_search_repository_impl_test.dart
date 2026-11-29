import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

String _fixture(String name) =>
    File('test/fixtures/trade_search/$name.json').readAsStringSync();

/// Rate limit headers as the live site sent them.
const _searchHeaders = {
  'x-rate-limit-policy': ['trade-search-request-limit'],
  'x-rate-limit-rules': ['Ip'],
  'x-rate-limit-ip': ['5:10:60,15:60:300,30:300:1800,600:21600:3600'],
  'x-rate-limit-ip-state': ['1:10:0,1:60:0,1:300:0,1:21600:0'],
};

/// A fake trade site: answers search and fetch from fixtures, or with the
/// response [respond] gives for a path.
class _FakeTradeSite implements HttpClientAdapter {
  new({this.respond});

  final (int, String, Map<String, List<String>>)? Function(String path)?
  respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (status, body, headers) =
        respond?.call(options.path) ??
        (options.path.startsWith('/api/trade2/search')
            ? (200, _fixture('search_response'), _searchHeaders)
            : (
                200,
                _fixture('fetch_response'),
                const <String, List<String>>{},
              ));
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        ...headers,
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeTradeSite site;
  late RateLimitInterceptor rateLimits;

  TradeSearchRepositoryImpl repository() {
    final dio = createTradeDio(rateLimits: rateLimits)
      ..httpClientAdapter = site;
    return TradeSearchRepositoryImpl(TradeSearchRemoteDataSource(dio));
  }

  setUp(() {
    site = _FakeTradeSite();
    rateLimits = RateLimitInterceptor();
  });

  const query = TradeSearchQuery(type: 'Siege Crossbow', rarity: .nonUnique);

  group(TradeSearchRepositoryImpl, () {
    test('searches, then fetches the cheapest listings once', () async {
      final result = await repository().search(query, league: 'Runes of Aldur');

      expect(site.requests.map((r) => (r.method, r.path)), [
        ('POST', '/api/trade2/search/poe2/Runes%20of%20Aldur'),
        ('GET', '/api/trade2/fetch/${_resultIds().join(',')}'),
      ]);
      expect(site.requests.last.queryParameters, {'query': result.queryId});
      expect(
        jsonDecode(jsonEncode(site.requests.first.data)),
        jsonDecode(jsonEncode(toSearchRequestDto(query).toJson())),
      );
      expect(result.total, 5493);
      expect(result.league, 'Runes of Aldur');
    });

    test('maps prices and listing details from a real fetch', () async {
      final result = await repository().search(query, league: 'Standard');

      expect(result.listings.map((l) => l.price), const [
        ListingPrice(amount: 3, currency: 'transmute', type: '~b/o'),
        ListingPrice(amount: 1, currency: 'exalted', type: '~b/o'),
      ]);
      expect(
        result.listings.first.indexedAt,
        DateTime.utc(2026, 9, 9, 19, 48, 38),
      );
      expect(result.listings.every((l) => !l.isSellerOnline), isTrue);
    });

    test('fetches at most listingCount ids', () async {
      await repository().search(query, league: 'Standard', listingCount: 2);

      expect(site.requests.last.path.split(',').length, 2);
    });

    test('no fetch when nothing matches', () async {
      site = _FakeTradeSite(
        respond: (path) => path.startsWith('/api/trade2/search')
            ? (200, '{"id": "q", "result": [], "total": 0}', _searchHeaders)
            : null,
      );

      final result = await repository().search(query, league: 'Standard');

      expect(result.total, 0);
      expect(result.listings, isEmpty);
      expect(site.requests, hasLength(1));
    });

    test('skips listings that are gone (null in the fetch result)', () async {
      // Synthetic: a fetch result with a null entry.
      site = _FakeTradeSite(
        respond: (path) => path.startsWith('/api/trade2/fetch')
            ? (
                200,
                '{"result": [null, {"id": "a", "listing": '
                    '{"price": {"amount": 2, "currency": "divine"}}}]}',
                const {},
              )
            : null,
      );

      final result = await repository().search(query, league: 'Standard');

      expect(result.listings.single.id, 'a');
      expect(result.listings.single.price?.currency, 'divine');
    });

    test("the site's error message becomes a TradeApiException", () {
      site = _FakeTradeSite(
        respond: (_) => (
          400,
          '{"error": {"code": 2, "message": "Invalid query"}}',
          const {},
        ),
      );

      expect(
        repository().search(query, league: 'Standard'),
        throwsA(
          isA<TradeApiException>()
              .having((e) => e.statusCode, 'status', 400)
              .having((e) => e.message, 'message', contains('Invalid query')),
        ),
      );
    });

    test(
      '429 becomes TradeRateLimitedException and blocks the policy',
      () async {
        site = _FakeTradeSite(
          respond: (_) => (
            429,
            '{"error": {"code": 3, "message": "Rate limit exceeded"}}',
            {
              ..._searchHeaders,
              'retry-after': ['57'],
            },
          ),
        );

        await expectLater(
          repository().search(query, league: 'Standard'),
          throwsA(
            isA<TradeRateLimitedException>().having(
              (e) => e.retryAfter,
              'retryAfter',
              const Duration(seconds: 57),
            ),
          ),
        );

        // The next search fails at once, without a request.
        final before = site.requests.length;
        await expectLater(
          repository().search(query, league: 'Standard'),
          throwsA(isA<TradeRateLimitedException>()),
        );
        expect(site.requests, hasLength(before));
      },
    );

    test('response headers update the search limiter', () async {
      await repository().search(query, league: 'Standard');

      expect(rateLimits.limiter('search').rules.map((r) => r.toString()), [
        '5:10:60',
        '15:60:300',
        '30:300:1800',
        '600:21600:3600',
      ]);
    });
  });

  group(SearchListings, () {
    test('passes the query, league and count to the repository', () async {
      await SearchListings(repository())(
        query,
        league: 'Standard',
        listingCount: 1,
      );

      expect(site.requests.first.path, endsWith('/Standard'));
      expect(site.requests.last.path.split(',').length, 1);
    });
  });
}

List<String> _resultIds() =>
    ((jsonDecode(_fixture('search_response')) as Map<String, dynamic>)['result']
            as List<dynamic>)
        .cast<String>();
