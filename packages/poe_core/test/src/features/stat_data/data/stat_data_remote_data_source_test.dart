import 'package:poe_core/poe_core.dart';
import 'package:poe_core/src/features/stat_data/data/stat_data_mappers.dart';
import 'package:test/test.dart';

import '../../../../helpers/trade_data_fixtures.dart';

void main() {
  group(StatDataRemoteDataSource, () {
    late FakeHttpAdapter adapter;
    late StatDataRemoteDataSource remote;

    setUp(() {
      adapter = FakeHttpAdapter(
        (path) => (200, tradeDataJson(path.split('/').last)),
      );
      remote = StatDataRemoteDataSource(fakeDio(adapter));
    });

    test('downloads and maps the stats, keeping the group', () async {
      final stats = mapStats(await remote.fetchStats());

      expect(adapter.requests, ['/api/trade2/data/stats']);
      expect(
        stats.first,
        const TradeStat(
          id: 'explicit.stat_1050105434',
          text: '# to maximum Mana',
          category: 'explicit',
        ),
      );
      expect(stats.map((s) => s.category).toSet(), {'explicit', 'implicit'});
    });

    test('maps base types, uniques and legacy uniques', () async {
      final items = mapItems(await remote.fetchItems());

      expect(
        items.first,
        const TradeItemEntry(category: 'accessory', type: 'Crimson Amulet'),
      );
      expect(
        items.firstWhere((i) => i.name == 'Andvarius'),
        const TradeItemEntry(
          category: 'accessory',
          type: 'Gold Ring',
          name: 'Andvarius',
          isUnique: true,
        ),
      );
      expect(items.last.discriminator, 'legacy');
    });

    test('keeps only Path of Exile 2 leagues', () async {
      final leagues = mapLeagues(await remote.fetchLeagues());

      expect(
        leagues,
        contains(const TradeLeague(id: 'Standard', text: 'Standard')),
      );
      expect(leagues.where((l) => l.text.contains('PoE 1')), isEmpty);
    });

    test('an error status becomes a TradeApiException with the status', () {
      adapter = FakeHttpAdapter((_) => (503, '{"error": "maintenance"}'));
      remote = StatDataRemoteDataSource(fakeDio(adapter));

      expect(
        remote.fetchStats(),
        throwsA(
          isA<TradeApiException>().having((e) => e.statusCode, 'status', 503),
        ),
      );
    });

    test('an unexpected JSON shape becomes a TradeApiException', () {
      adapter = FakeHttpAdapter((_) => (200, '{"result": "not a list"}'));
      remote = StatDataRemoteDataSource(fakeDio(adapter));

      expect(remote.fetchStats(), throwsA(isA<TradeApiException>()));
    });
  });
}
