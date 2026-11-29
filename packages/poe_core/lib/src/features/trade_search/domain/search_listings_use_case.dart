import 'package:poe_core/src/core/network/trade_api_exception.dart';
import 'package:poe_core/src/core/network/trade_rate_limited_exception.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';
import 'package:poe_core/src/features/trade_search/domain/entities/trade_listing.dart';
import 'package:poe_core/src/features/trade_search/domain/trade_search_repository.dart';

/// Finds the cheapest listings for a trade search.
class SearchListings {
  /// Creates the use case.
  const new(this._repository);

  final TradeSearchRepository _repository;

  /// Runs [query] in [league] and returns the total and the cheapest
  /// [listingCount] listings.
  ///
  /// Throws a [TradeRateLimitedException] when the rate limit needs a long
  /// pause, and a [TradeApiException] for any other failure.
  Future<TradeSearchResult> call(
    TradeSearchQuery query, {
    required String league,
    int listingCount = 10,
  }) => _repository.search(query, league: league, listingCount: listingCount);
}
