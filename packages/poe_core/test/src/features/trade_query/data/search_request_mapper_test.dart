import 'dart:convert';
import 'dart:io';

import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

/// Reads `test/fixtures/trade_search/<name>.json`: requests captured from
/// the trade site and a real (trimmed) search response.
Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/trade_search/$name.json').readAsStringSync())
        as Map<String, dynamic>;

/// The JSON a request would be sent as.
Object? _asSent(SearchRequestDto dto) => jsonDecode(jsonEncode(dto.toJson()));

void main() {
  group('toSearchRequestDto', () {
    test("matches the trade site's own request for a unique", () {
      // Captured from the trade website. Its `trade_filters.indexed` came
      // from the user's own search settings; the app does not set it.
      final site = _fixture('site_request_unique_ring');
      ((site['query'] as Map<String, dynamic>)['filters']
              as Map<String, dynamic>)
          .remove('trade_filters');

      final dto = toSearchRequestDto(
        const TradeSearchQuery(
          name: "Kalandra's Touch",
          type: 'Ring',
          rarity: .unique,
          corrupted: false,
        ),
      );

      expect(_asSent(dto), site);
    });

    test('matches a stat-filter request the trade site accepted', () {
      final dto = toSearchRequestDto(
        const TradeSearchQuery(
          type: 'Sekhema Sandals',
          rarity: .rare,
          stats: [
            StatFilter(
              id: 'explicit.stat_3299347043',
              text: '# to maximum Life',
              min: 50,
            ),
          ],
        ),
      );

      expect(_asSent(dto), _fixture('accepted_request_stat_filter'));
    });

    test('writes bounds as whole numbers when whole, and keeps decimals', () {
      final dto = toSearchRequestDto(
        const TradeSearchQuery(
          stats: [
            StatFilter(id: 'a', text: 'a', min: 81, disabled: true),
            StatFilter(id: 'b', text: 'b', max: -65.7),
            StatFilter(id: 'c', text: 'c'),
          ],
        ),
      );

      final json = jsonEncode(dto.toJson());
      expect(json, contains('{"id":"a","value":{"min":81},"disabled":true}'));
      expect(
        json,
        contains('{"id":"b","value":{"max":-65.7},"disabled":false}'),
      );
      expect(json, contains('{"id":"c","disabled":false}'));
    });

    test('maps every listing status and rarity option', () {
      String status(ListingStatus s) =>
          toSearchRequestDto(TradeSearchQuery(status: s)).query.status.option!;
      String? rarity(RarityFilter r) =>
          toSearchRequestDto(TradeSearchQuery(rarity: r))
              .query
              .filters['type_filters']!
              .filters['rarity']!
              .option;

      expect(ListingStatus.values.map(status), [
        'securable',
        'online',
        'onlineleague',
        'available',
        'any',
      ]);
      expect(RarityFilter.values.map(rarity), [
        'normal',
        'magic',
        'rare',
        'unique',
        'nonunique',
      ]);
    });
  });

  group(SearchResponseDto, () {
    test('parses a real search response', () {
      final response = SearchResponseDto.fromJson(_fixture('search_response'));

      expect(response.id, startsWith('H4sI'));
      expect(response.result, hasLength(3));
      expect(response.total, 5493);
      expect(response.complexity, 9);
    });
  });
}
