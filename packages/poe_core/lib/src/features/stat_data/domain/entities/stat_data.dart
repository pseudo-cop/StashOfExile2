import 'package:freezed_annotation/freezed_annotation.dart';

part 'stat_data.freezed.dart';

/// The trade site's reference data: every searchable stat, every item base
/// and unique, and the current leagues.
@freezed
abstract class StatData with _$StatData {
  /// Creates the reference data.
  const factory({
    /// Every stat the trade search can filter on.
    required List<TradeStat> stats,

    /// Every item base type and unique item.
    required List<TradeItemEntry> items,

    /// The Path of Exile 2 leagues.
    required List<TradeLeague> leagues,

    /// When this data was downloaded from the trade site.
    required DateTime fetchedAt,
  }) = _StatData;
}

/// A stat the trade search can filter on, such as `# to maximum Mana`.
@freezed
abstract class TradeStat with _$TradeStat {
  /// Creates a trade stat.
  const factory({
    /// The id used in search queries, such as `explicit.stat_1050105434`.
    required String id,

    /// The stat text with `#` for numbers, such as `# to maximum Mana`.
    required String text,

    /// The trade site's stat group: `explicit`, `implicit`, `fractured`,
    /// `crafted`, `desecrated`, `rune`, `enchant`, `pseudo`, and so on.
    required String category,
  }) = _TradeStat;
}

/// An item base type or unique item, such as `Gold Ring` or
/// `Andvarius Gold Ring`.
@freezed
abstract class TradeItemEntry with _$TradeItemEntry {
  /// Creates an item entry.
  const factory({
    /// The trade site's item group: `accessory`, `armour`, `weapon`,
    /// `currency`, `gem`, `jewel`, `map`, `flask`, and so on.
    required String category,

    /// The base type, such as `Gold Ring`.
    required String type,

    /// The unique's name, such as `Andvarius`. Null for base types.
    String? name,

    /// Whether this entry is a unique item.
    @Default(false) bool isUnique,

    /// The trade site's discriminator, such as `legacy` for an older
    /// version of a unique. Null for most entries.
    String? discriminator,
  }) = _TradeItemEntry;
}

/// A Path of Exile 2 league, such as `Standard`.
@freezed
abstract class TradeLeague with _$TradeLeague {
  /// Creates a league.
  const factory({
    /// The id used in search URLs.
    required String id,

    /// The name to show.
    required String text,
  }) = _TradeLeague;
}
