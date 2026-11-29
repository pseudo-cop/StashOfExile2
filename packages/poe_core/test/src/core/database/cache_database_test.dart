import 'package:drift/native.dart';
import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

void main() {
  group(CacheDatabase, () {
    test('upgrading from version 1 rebuilds trade_stats and drops the '
        'cache timestamp', () async {
      // A database as version 1 created it: trade_stats keyed by id alone,
      // with a cached timestamp.
      final db = CacheDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(
              'CREATE TABLE trade_stats (id TEXT NOT NULL PRIMARY KEY, '
              'text TEXT NOT NULL, category TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE trade_items (id INTEGER NOT NULL PRIMARY KEY '
              'AUTOINCREMENT, category TEXT NOT NULL, type TEXT NOT NULL, '
              'name TEXT NULL, is_unique INTEGER NOT NULL DEFAULT 0 '
              'CHECK (is_unique IN (0, 1)), discriminator TEXT NULL)',
            )
            ..execute(
              'CREATE TABLE trade_leagues (id TEXT NOT NULL PRIMARY KEY, '
              'text TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE cache_meta (key TEXT NOT NULL PRIMARY KEY, '
              'value TEXT NOT NULL)',
            )
            ..execute(
              "INSERT INTO cache_meta VALUES ('stat_data.fetched_at', "
              "'2026-11-29T12:00:00.000Z')",
            )
            ..execute('PRAGMA user_version = 1'),
        ),
      );
      addTearDown(db.close);
      final local = StatDataLocalDataSource(db);

      expect(await local.read(), isNull, reason: 'forces a fresh download');

      final data = StatData(
        fetchedAt: DateTime.utc(2026, 11, 29),
        stats: const [
          TradeStat(
            id: 'explicit.stat_57434274',
            text: '#% increased Experience gain',
            category: 'explicit',
          ),
          TradeStat(
            id: 'explicit.stat_57434274',
            text: '#% increased Experience gain in Map',
            category: 'explicit',
          ),
        ],
        items: const [],
        leagues: const [],
      );
      await local.write(data);
      expect(await local.read(), data);
    });

    test('upgrading from version 2 adds the settings table and keeps the '
        'cache', () async {
      final db = CacheDatabase(
        NativeDatabase.memory(
          setup: (raw) => raw
            ..execute(
              'CREATE TABLE trade_stats (id TEXT NOT NULL, text TEXT NOT NULL, '
              'category TEXT NOT NULL, PRIMARY KEY (id, text))',
            )
            ..execute(
              'CREATE TABLE trade_items (id INTEGER NOT NULL PRIMARY KEY '
              'AUTOINCREMENT, category TEXT NOT NULL, type TEXT NOT NULL, '
              'name TEXT NULL, is_unique INTEGER NOT NULL DEFAULT 0 '
              'CHECK (is_unique IN (0, 1)), discriminator TEXT NULL)',
            )
            ..execute(
              'CREATE TABLE trade_leagues (id TEXT NOT NULL PRIMARY KEY, '
              'text TEXT NOT NULL)',
            )
            ..execute(
              'CREATE TABLE cache_meta (key TEXT NOT NULL PRIMARY KEY, '
              'value TEXT NOT NULL)',
            )
            ..execute(
              "INSERT INTO trade_leagues VALUES ('Standard', 'Standard')",
            )
            ..execute(
              "INSERT INTO cache_meta VALUES ('stat_data.fetched_at', "
              "'2026-11-29T12:00:00.000Z')",
            )
            ..execute('PRAGMA user_version = 2'),
        ),
      );
      addTearDown(db.close);

      final cached = await StatDataLocalDataSource(db).read();
      expect(cached?.leagues.single.id, 'Standard');

      final settings = SettingsRepositoryImpl(SettingsLocalDataSource(db));
      await settings.save(const AppSettings(league: 'Standard'));
      expect((await settings.load()).league, 'Standard');
    });
  });
}
