import 'package:logging/logging.dart';
import 'package:poe_core/src/core/network/trade_api_exception.dart';
import 'package:poe_core/src/features/stat_data/data/stat_data_local_data_source.dart';
import 'package:poe_core/src/features/stat_data/data/stat_data_mappers.dart';
import 'package:poe_core/src/features/stat_data/data/stat_data_remote_data_source.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';
import 'package:poe_core/src/features/stat_data/domain/stat_data_repository.dart';
import 'package:poe_core/src/features/stat_data/domain/stat_data_unavailable_exception.dart';

/// [StatDataRepository] that serves the local cache and refreshes it from
/// the trade site when it is older than [maxAge].
class StatDataRepositoryImpl implements StatDataRepository {
  /// Creates the repository. [_now] is injectable for tests.
  new({
    required this._remote,
    required this._local,
    this.maxAge = const Duration(hours: 24),
    this._now = DateTime.now,
  });

  /// How long cached data is used before it is downloaded again.
  final Duration maxAge;

  final StatDataRemoteDataSource _remote;
  final StatDataLocalDataSource _local;
  final DateTime Function() _now;

  static final _log = Logger('stat_data');

  @override
  Future<StatData> load({bool forceRefresh = false}) async {
    final cached = await _local.read();
    if (!forceRefresh &&
        cached != null &&
        _now().difference(cached.fetchedAt) < maxAge) {
      return cached;
    }

    try {
      final fresh = await _download();
      await _local.write(fresh);
      _log.info(
        'Downloaded trade data: ${fresh.stats.length} stats, '
        '${fresh.items.length} items, ${fresh.leagues.length} leagues',
      );
      return fresh;
    } on TradeApiException catch (error) {
      if (cached != null) {
        _log.warning('Could not refresh trade data; using the cache', error);
        return cached;
      }
      throw StatDataUnavailableException(
        'No cached trade data and the download failed: $error',
      );
    }
  }

  /// Downloads the three endpoints one after another, to stay polite.
  Future<StatData> _download() async {
    final stats = await _remote.fetchStats();
    final items = await _remote.fetchItems();
    final leagues = await _remote.fetchLeagues();
    return StatData(
      stats: mapStats(stats),
      items: mapItems(items),
      leagues: mapLeagues(leagues),
      fetchedAt: _now(),
    );
  }
}
