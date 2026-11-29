import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';

/// Provides the trade site's reference data, cached locally.
abstract interface class StatDataRepository {
  /// Returns the reference data.
  ///
  /// Uses the local cache while it is fresh, and downloads new data when it
  /// is stale or [forceRefresh] is true. When the download fails, falls back
  /// to the cache even if it is stale.
  ///
  /// Throws a `StatDataUnavailableException` when there is no cache and the
  /// download fails.
  Future<StatData> load({bool forceRefresh = false});
}
