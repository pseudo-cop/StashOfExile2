import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'cache_database.g.dart';

/// Stats from the trade site's `data/stats` endpoint.
///
/// Keyed by id and text: the trade site lists some stats under one id with
/// several wordings, such as `... in this Area` and `... in Map`.
class TradeStatRows extends Table {
  @override
  String get tableName => 'trade_stats';

  /// The stat id, such as `explicit.stat_1050105434`.
  TextColumn get id => text()();

  /// The stat text with `#` for numbers.
  TextColumn get statText => text().named('text')();

  /// The stat group, such as `explicit`.
  TextColumn get category => text()();

  @override
  Set<Column<Object>> get primaryKey => {id, statText};
}

/// Items from the trade site's `data/items` endpoint.
class TradeItemRows extends Table {
  @override
  String get tableName => 'trade_items';

  /// Row id.
  IntColumn get id => integer().autoIncrement()();

  /// The item group, such as `accessory`.
  TextColumn get category => text()();

  /// The base type.
  TextColumn get type => text()();

  /// The unique's name.
  TextColumn get name => text().nullable()();

  /// Whether the item is unique.
  BoolColumn get isUnique => boolean().withDefault(const Constant(false))();

  /// The trade site's discriminator, such as `legacy`.
  TextColumn get discriminator => text().nullable()();
}

/// Path of Exile 2 leagues from the trade site's `data/leagues` endpoint.
class TradeLeagueRows extends Table {
  @override
  String get tableName => 'trade_leagues';

  /// The league id.
  TextColumn get id => text()();

  /// The display name.
  TextColumn get leagueText => text().named('text')();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Key/value facts about the cache, such as when it was filled.
class CacheMetaRows extends Table {
  @override
  String get tableName => 'cache_meta';

  /// The key.
  TextColumn get key => text()();

  /// The value.
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// The user's settings: one JSON document per key.
///
/// Not a cache: migrations must keep these rows.
class SettingRows extends Table {
  @override
  String get tableName => 'settings';

  /// The key, such as `app`.
  TextColumn get key => text()();

  /// The JSON document.
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// The local SQLite database: the trade reference data cache and the
/// user's settings.
@DriftDatabase(
  tables: [
    TradeStatRows,
    TradeItemRows,
    TradeLeagueRows,
    CacheMetaRows,
    SettingRows,
  ],
)
class CacheDatabase extends _$CacheDatabase {
  /// Creates the database on the query executor [e].
  new(super.e);

  /// Opens (or creates) the database file at [file], off the main isolate.
  factory open(File file) =>
      CacheDatabase(NativeDatabase.createInBackground(file));

  /// An in-memory database, for tests.
  factory inMemory() => CacheDatabase(NativeDatabase.memory());

  /// Version history:
  /// 1. First cache.
  /// 2. `trade_stats` keyed by id and text instead of id.
  /// 3. `settings` table.
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // A cache only: rebuild the table and let the next load refill it.
        await m.deleteTable(tradeStatRows.actualTableName);
        await m.createTable(tradeStatRows);
        await delete(cacheMetaRows).go();
      }
      if (from < 3) await m.createTable(settingRows);
    },
  );
}
