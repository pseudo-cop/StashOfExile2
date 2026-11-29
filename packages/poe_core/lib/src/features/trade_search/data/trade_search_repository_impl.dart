import 'dart:math' as math;

import 'package:logging/logging.dart';
import 'package:poe_core/src/features/trade_query/data/search_request_mapper.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';
import 'package:poe_core/src/features/trade_search/data/dtos/fetch_dtos.dart';
import 'package:poe_core/src/features/trade_search/data/trade_search_remote_data_source.dart';
import 'package:poe_core/src/features/trade_search/domain/entities/trade_listing.dart';
import 'package:poe_core/src/features/trade_search/domain/trade_search_repository.dart';

/// [TradeSearchRepository] on the trade site: one search request, then one
/// fetch request for the cheapest listings.
class TradeSearchRepositoryImpl implements TradeSearchRepository {
  /// Creates the repository.
  const new(this._remote);

  final TradeSearchRemoteDataSource _remote;

  static final _log = Logger('trade_search');

  @override
  Future<TradeSearchResult> search(
    TradeSearchQuery query, {
    required String league,
    int listingCount = 10,
  }) async {
    final found = await _remote.search(
      toSearchRequestDto(query),
      league: league,
    );
    final count = math.min(
      math.min(listingCount, TradeSearchRemoteDataSource.maxFetchIds),
      found.result.length,
    );
    _log.info('Search in $league: ${found.total} listings');

    final listings = count == 0
        ? const <TradeListing>[]
        : [
            for (final result in (await _remote.fetch(
              found.result.sublist(0, count),
              queryId: found.id,
            )).result)
              if (result != null) _listing(result),
          ];
    return TradeSearchResult(
      league: league,
      queryId: found.id,
      total: found.total,
      listings: listings,
    );
  }

  static TradeListing _listing(FetchResultDto dto) => TradeListing(
    id: dto.id,
    price: switch (dto.listing.price) {
      final price? => ListingPrice(
        amount: price.amount.toDouble(),
        currency: price.currency,
        type: price.type,
      ),
      null => null,
    },
    indexedAt: DateTime.tryParse(dto.listing.indexed ?? ''),
    isSellerOnline: dto.listing.account?.online != null,
  );
}
