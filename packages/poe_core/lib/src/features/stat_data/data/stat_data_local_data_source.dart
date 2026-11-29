import 'package:drift/drift.dart';
import 'package:poe_core/src/core/database/cache_database.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';

/// Reads and writes the trade reference data in the [CacheDatabase].
class StatDataLocalDataSource {
  /// Creates the data source.
  const new(this._db);

  final CacheDatabase _db;

  static const _fetchedAtKey = 'stat_data.fetched_at';

  /// Returns the cached data, or null when nothing has been cached yet.
  Future<StatData?> read() async {
    final meta = await (_db.select(
      _db.cacheMetaRows,
    )..where((row) => row.key.equals(_fetchedAtKey))).getSingleOrNull();
    if (meta == null) return null;
    final fetchedAt = DateTime.tryParse(meta.value);
    if (fetchedAt == null) return null;

    final stats = await _db.select(_db.tradeStatRows).get();
    final items = await _db.select(_db.tradeItemRows).get();
    final leagues = await _db.select(_db.tradeLeagueRows).get();
    return StatData(
      fetchedAt: fetchedAt,
      stats: [
        for (final row in stats)
          TradeStat(id: row.id, text: row.statText, category: row.category),
      ],
      items: [
        for (final row in items)
          TradeItemEntry(
            category: row.category,
            type: row.type,
            name: row.name,
            isUnique: row.isUnique,
            discriminator: row.discriminator,
          ),
      ],
      leagues: [
        for (final row in leagues)
          TradeLeague(id: row.id, text: row.leagueText),
      ],
    );
  }

  /// Replaces the cached data with [data] in one transaction.
  Future<void> write(StatData data) => _db.transaction(() async {
    await _db.delete(_db.tradeStatRows).go();
    await _db.delete(_db.tradeItemRows).go();
    await _db.delete(_db.tradeLeagueRows).go();
    await _db.batch((batch) {
      batch
        ..insertAll(_db.tradeStatRows, [
          for (final stat in data.stats)
            TradeStatRowsCompanion.insert(
              id: stat.id,
              statText: stat.text,
              category: stat.category,
            ),
        ])
        ..insertAll(_db.tradeItemRows, [
          for (final item in data.items)
            TradeItemRowsCompanion.insert(
              category: item.category,
              type: item.type,
              name: Value(item.name),
              isUnique: Value(item.isUnique),
              discriminator: Value(item.discriminator),
            ),
        ])
        ..insertAll(_db.tradeLeagueRows, [
          for (final league in data.leagues)
            TradeLeagueRowsCompanion.insert(
              id: league.id,
              leagueText: league.text,
            ),
        ])
        ..insert(
          _db.cacheMetaRows,
          CacheMetaRowsCompanion.insert(
            key: _fetchedAtKey,
            value: data.fetchedAt.toUtc().toIso8601String(),
          ),
          mode: InsertMode.insertOrReplace,
        );
    });
  });
}
