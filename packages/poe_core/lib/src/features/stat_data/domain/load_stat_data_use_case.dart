import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';
import 'package:poe_core/src/features/stat_data/domain/stat_data_repository.dart';
import 'package:poe_core/src/features/stat_data/domain/stat_data_unavailable_exception.dart';

/// Loads the trade site's reference data (stats, items, leagues).
class LoadStatData {
  /// Creates the use case.
  const new(this._repository);

  final StatDataRepository _repository;

  /// Returns the cached data, downloading it first when the cache is stale
  /// or [forceRefresh] is true.
  ///
  /// Throws a [StatDataUnavailableException] when there is no cache and the
  /// download fails.
  Future<StatData> call({bool forceRefresh = false}) =>
      _repository.load(forceRefresh: forceRefresh);
}
