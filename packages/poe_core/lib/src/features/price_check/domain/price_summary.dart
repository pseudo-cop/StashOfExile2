import 'package:poe_core/src/features/price_check/domain/entities/price_check.dart';
import 'package:poe_core/src/features/trade_search/domain/entities/trade_listing.dart';

/// Groups consecutive listings that ask the same price, keeping the
/// cheapest-first order of the search: `2 chaos, 2 chaos, 10 chaos` becomes
/// `2 chaos ×2, 10 chaos`. Listings without a price are left out.
List<PriceGroup> summarizePrices(List<TradeListing> listings) {
  final groups = <PriceGroup>[];
  for (final listing in listings) {
    final price = listing.price;
    if (price == null) continue;
    final last = groups.isEmpty ? null : groups.last;
    if (last != null &&
        last.amount == price.amount &&
        last.currency == price.currency) {
      groups[groups.length - 1] = last.copyWith(count: last.count + 1);
    } else {
      groups.add(
        PriceGroup(amount: price.amount, currency: price.currency, count: 1),
      );
    }
  }
  return groups;
}
