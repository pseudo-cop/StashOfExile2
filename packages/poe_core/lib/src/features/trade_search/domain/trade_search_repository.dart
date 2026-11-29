import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';
import 'package:poe_core/src/features/trade_search/domain/entities/trade_listing.dart';

/// Searches the trade site.
abstract interface class TradeSearchRepository {
  /// Runs [query] in [league] and fetches the [listingCount] cheapest
  /// listings (at most 10, one fetch request).
  ///
  /// Throws a `TradeRateLimitedException` when the rate limit needs a long
  /// pause, and a `TradeApiException` for any other failure.
  Future<TradeSearchResult> search(
    TradeSearchQuery query, {
    required String league,
    int listingCount = 10,
  });
}
