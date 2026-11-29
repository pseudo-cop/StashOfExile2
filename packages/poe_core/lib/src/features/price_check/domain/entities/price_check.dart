import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

part 'price_check.freezed.dart';

/// An item ready to be priced: what was parsed, and the search for it.
@freezed
abstract class PreparedPriceCheck with _$PreparedPriceCheck {
  /// Creates a prepared price check.
  const factory({
    /// The parsed item.
    required ParsedItem item,

    /// The search built for it, and the lines it could not use.
    required BuiltTradeQuery built,
  }) = _PreparedPriceCheck;
}

/// Listings that share a price, such as two listings at 2 chaos.
@freezed
abstract class PriceGroup with _$PriceGroup {
  /// Creates a group.
  const factory({
    /// The amount, such as 2.
    required double amount,

    /// The currency id, such as `chaos`.
    required String currency,

    /// How many of the listings ask this price.
    required int count,
  }) = _PriceGroup;
}
