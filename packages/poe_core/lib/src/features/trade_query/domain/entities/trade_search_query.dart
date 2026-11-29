import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/stat_match.dart';

part 'trade_search_query.freezed.dart';

/// A trade search, independent of the trade site's JSON: what the overlay
/// shows as editable filters and what the trade client sends.
@freezed
abstract class TradeSearchQuery with _$TradeSearchQuery {
  /// Creates a search.
  const factory({
    /// Which listings to include.
    @Default(ListingStatus.securable) ListingStatus status,

    /// The unique's name, such as `Kalandra's Touch`.
    String? name,

    /// The base type, such as `Ring`.
    String? type,

    /// The rarity filter.
    RarityFilter? rarity,

    /// Whether the item must be corrupted (true), must not be (false), or
    /// either (null).
    bool? corrupted,

    /// The item quality bounds (`type_filters.quality`).
    RangeFilter? quality,

    /// The item level bounds (`type_filters.ilvl`).
    RangeFilter? itemLevel,

    /// The augmentable (rune) socket count bounds
    /// (`equipment_filters.rune_sockets`).
    RangeFilter? runeSockets,

    /// The stat filters, in the item's modifier order.
    @Default(<StatFilter>[]) List<StatFilter> stats,
  }) = _TradeSearchQuery;
}

/// Which listings a search includes (`status` on the trade site).
enum ListingStatus {
  /// Instant buyout listings: the trade site's own default.
  securable,

  /// Sellers who are online.
  online,

  /// Sellers who are online in the league.
  onlineLeague,

  /// Every listing that is still available.
  available,

  /// Every listing.
  any,
}

/// The trade site's rarity filter.
enum RarityFilter {
  /// Normal items.
  normal,

  /// Magic items.
  magic,

  /// Rare items.
  rare,

  /// Unique items.
  unique,

  /// Any rarity except unique.
  nonUnique,
}

/// One stat filter, such as `# to maximum Life` with a minimum of 90.
@freezed
abstract class StatFilter with _$StatFilter {
  /// Creates a stat filter.
  const factory({
    /// The trade stat id, such as `explicit.stat_3299347043`.
    required String id,

    /// The trade stat text, such as `# to maximum Life`, for display.
    required String text,

    /// The lowest value to search for.
    double? min,

    /// The highest value to search for.
    double? max,

    /// Whether the filter is switched off: kept in the query so the user can
    /// turn it on, but not applied.
    @Default(false) bool disabled,

    /// The item's own value for this stat, for display.
    double? itemValue,

    /// Set when the item's modifier is fractured or desecrated: [id] is
    /// then either the origin's stat (the modifier must have that origin)
    /// or the plain explicit stat (any origin).
    StatOrigin? origin,
  }) = _StatFilter;

  const new _();

  /// Whether the search requires the modifier's origin, such as fractured.
  bool get requiresOrigin => origin != null && id == origin!.originId;
}

/// Where a special modifier comes from, as the trade site groups stats.
enum ModifierOrigin {
  /// A fractured modifier (`fractured.stat_…`).
  fractured,

  /// A desecrated modifier (`desecrated.stat_…`).
  desecrated,
}

/// The two ways to search a fractured or desecrated modifier.
///
/// The trade site lists such a modifier under both its origin's stat and
/// the explicit stat (checked live: a fractured stat filter and the same
/// filter plus its explicit stat find the same listings), so the explicit
/// stat matches the modifier whatever its origin.
@freezed
abstract class StatOrigin with _$StatOrigin {
  /// Creates the choice.
  const factory({
    /// Where the item's modifier comes from.
    required ModifierOrigin kind,

    /// The origin's stat id, such as `fractured.stat_1050105434`.
    required String originId,

    /// The explicit stat id, such as `explicit.stat_1050105434`.
    required String anyId,
  }) = _StatOrigin;
}

/// Bounds on a whole-number item property, such as quality of at least 10.
@freezed
abstract class RangeFilter with _$RangeFilter {
  /// Creates the bounds.
  const factory({
    /// The lowest value to search for.
    int? min,

    /// The highest value to search for.
    int? max,

    /// Whether the filter is switched off: kept in the query so the user can
    /// turn it on, but not applied.
    @Default(false) bool disabled,
  }) = _RangeFilter;
}

/// A built search and the item lines it could not turn into filters.
@freezed
abstract class BuiltTradeQuery with _$BuiltTradeQuery {
  /// Creates the result.
  const factory({
    /// The search.
    required TradeSearchQuery query,

    /// Modifier lines with no trade stat; they are not in the search.
    @Default(<UnmatchedLine>[]) List<UnmatchedLine> unmatched,

    /// Whether the item's base type was found in the trade data. When
    /// false, a magic item's search has no type.
    @Default(true) bool isBaseTypeKnown,
  }) = _BuiltTradeQuery;
}
