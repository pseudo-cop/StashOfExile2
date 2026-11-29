import 'package:freezed_annotation/freezed_annotation.dart';

part 'trade_listing.freezed.dart';

/// The result of a trade search: how many listings match, and the cheapest
/// ones with their prices.
@freezed
abstract class TradeSearchResult with _$TradeSearchResult {
  /// Creates a result.
  const factory({
    /// The league searched.
    required String league,

    /// The trade site's id for this search, for opening it on the website.
    required String queryId,

    /// How many listings match.
    required int total,

    /// The cheapest listings, cheapest first.
    required List<TradeListing> listings,
  }) = _TradeSearchResult;
}

/// One listing on the trade site.
@freezed
abstract class TradeListing with _$TradeListing {
  /// Creates a listing.
  const factory({
    /// The listing id.
    required String id,

    /// The asking price; null when the item is listed without one.
    ListingPrice? price,

    /// When the listing was last indexed by the trade site.
    DateTime? indexedAt,

    /// Whether the seller is online.
    @Default(false) bool isSellerOnline,
  }) = _TradeListing;
}

/// An asking price, such as `~b/o 3 transmute`.
@freezed
abstract class ListingPrice with _$ListingPrice {
  /// Creates a price.
  const factory({
    /// The amount, such as 3.
    required double amount,

    /// The currency id, such as `exalted`, `divine` or `chaos`.
    required String currency,

    /// The note type, such as `~b/o` (buyout) or `~price`.
    String? type,
  }) = _ListingPrice;
}
