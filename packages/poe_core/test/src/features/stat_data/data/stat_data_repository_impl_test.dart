import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

import '../../../../helpers/trade_data_fixtures.dart';

void main() {
  group(StatDataRepositoryImpl, () {
    final now = DateTime.utc(2026, 11, 29, 12);
    late CacheDatabase db;
    late StatDataLocalDataSource local;
    late FakeHttpAdapter adapter;
    var online = true;

    setUp(() {
      online = true;
      db = CacheDatabase.inMemory();
      local = StatDataLocalDataSource(db);
      adapter = FakeHttpAdapter(
        (path) =>
            online ? (200, tradeDataJson(path.split('/').last)) : (503, '{}'),
      );
    });

    tearDown(() => db.close());

    StatDataRepositoryImpl repository() => StatDataRepositoryImpl(
      remote: StatDataRemoteDataSource(fakeDio(adapter)),
      local: local,
      now: () => now,
    );

    Future<void> cacheFetchedAt(DateTime fetchedAt) => local.write(
      StatData(
        stats: const [TradeStat(id: 'x', text: 'cached', category: 'explicit')],
        items: const [],
        leagues: const [],
        fetchedAt: fetchedAt,
      ),
    );

    test('downloads and caches when there is no cache', () async {
      final data = await repository().load();

      expect(adapter.requests, [
        '/api/trade2/data/stats',
        '/api/trade2/data/items',
        '/api/trade2/data/leagues',
      ]);
      expect(data.stats, isNotEmpty);
      expect(data.fetchedAt, now);
      expect(await local.read(), data);
    });

    test('uses a fresh cache without downloading', () async {
      await cacheFetchedAt(now.subtract(const Duration(hours: 2)));

      final data = await repository().load();

      expect(adapter.requests, isEmpty);
      expect(data.stats.single.text, 'cached');
    });

    test('downloads again when the cache is older than a day', () async {
      await cacheFetchedAt(now.subtract(const Duration(hours: 25)));

      final data = await repository().load();

      expect(adapter.requests, hasLength(3));
      expect(data.stats.first.text, '# to maximum Mana');
    });

    test('forceRefresh downloads even with a fresh cache', () async {
      await cacheFetchedAt(now);

      await repository().load(forceRefresh: true);

      expect(adapter.requests, hasLength(3));
    });

    test('falls back to a stale cache when the download fails', () async {
      await cacheFetchedAt(now.subtract(const Duration(days: 3)));
      online = false;

      final data = await repository().load();

      expect(data.stats.single.text, 'cached');
    });

    test('throws StatDataUnavailableException with no cache, offline', () {
      online = false;

      expect(repository().load(), throwsA(isA<StatDataUnavailableException>()));
    });
  });

  group(LoadStatData, () {
    test('passes forceRefresh to the repository', () async {
      final repository = _RecordingRepository();

      await LoadStatData(repository)(forceRefresh: true);

      expect(repository.forceRefreshArgs, [true]);
    });
  });
}

class _RecordingRepository implements StatDataRepository {
  final forceRefreshArgs = <bool>[];

  @override
  Future<StatData> load({bool forceRefresh = false}) async {
    forceRefreshArgs.add(forceRefresh);
    return StatData(
      stats: const [],
      items: const [],
      leagues: const [],
      fetchedAt: DateTime.utc(2026),
    );
  }
}
