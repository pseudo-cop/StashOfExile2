import 'package:poe_core/src/core/database/cache_database.dart';

/// Reads and writes settings documents in the [CacheDatabase]'s `settings`
/// table, one JSON text per key.
class SettingsLocalDataSource {
  /// Creates the data source.
  const new(this._db);

  final CacheDatabase _db;

  /// The stored text for [key], or null when there is none.
  Future<String?> read(String key) async {
    final row = await (_db.select(
      _db.settingRows,
    )..where((row) => row.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  /// Stores [value] under [key], replacing what was there.
  Future<void> write(String key, String value) => _db
      .into(_db.settingRows)
      .insertOnConflictUpdate(
        SettingRowsCompanion.insert(key: key, value: value),
      );
}
