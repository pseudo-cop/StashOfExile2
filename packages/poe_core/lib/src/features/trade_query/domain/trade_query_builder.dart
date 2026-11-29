import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/search_options.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/stat_match.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

/// Turns a parsed item and its matched stats into a [TradeSearchQuery].
///
/// Defaults, per kind of item:
/// - Unique: name and base type; its modifiers are added as switched-off
///   filters the user can turn on.
/// - Normal, magic, rare equipment: base type, any non-unique rarity, and a
///   filter per matched modifier line with [rollFraction] of the item's roll
///   as the bound. Rune lines are switched off: runes can be replaced.
/// - Anything else (currency, gems, and so on): base type only.
///
/// The corrupted state of equipment and uniques is copied from the item.
/// Their quality, item level and rune socket count are added as switched-off
/// minimums the user can turn on.
class TradeQueryBuilder {
  /// Creates the builder. [rollFraction] is the share of each roll used as
  /// the filter bound, so similar items are found too.
  const new({this.rollFraction = SearchOptions.defaultRollFraction});

  /// The share of the item's roll used as the filter bound.
  final double rollFraction;

  static const Set<ItemRarity> _equipmentRarities = {
    ItemRarity.normal,
    ItemRarity.magic,
    ItemRarity.rare,
  };

  /// Builds the search for [item]. [baseType] is the item's resolved base
  /// type, and [matches] its matched modifier lines.
  ///
  /// A fractured or desecrated modifier's filter gets a [StatOrigin], so
  /// the user can search it with or without that origin. [statIds] are the
  /// trade site's stat ids; the choice is only offered when the explicit
  /// stat is among them. Null skips that check.
  BuiltTradeQuery build(
    ParsedItem item, {
    required TradeItemEntry? baseType,
    required StatMatchResult matches,
    Set<String>? statIds,
  }) {
    if (item.rarity == ItemRarity.unique) {
      return BuiltTradeQuery(
        query: TradeSearchQuery(
          name: baseType?.name ?? item.name,
          type: baseType?.type ?? item.typeLine,
          rarity: .unique,
          corrupted: item.isCorrupted,
          quality: _atLeast(item.quality?.percent),
          itemLevel: _atLeast(item.itemLevel),
          runeSockets: _atLeast(_socketCount(item)),
          stats: [
            for (final match in matches.matched)
              _filter(match, disabled: true, statIds: statIds),
          ],
        ),
        unmatched: matches.unmatched,
        isBaseTypeKnown: baseType != null,
      );
    }

    if (_equipmentRarities.contains(item.rarity)) {
      // A magic item's name carries its affixes, so without a resolved base
      // type there is no type to search for.
      final type =
          baseType?.type ??
          (item.rarity == ItemRarity.magic ? null : item.typeLine);
      return BuiltTradeQuery(
        query: TradeSearchQuery(
          type: type,
          rarity: .nonUnique,
          corrupted: item.isCorrupted,
          quality: _atLeast(item.quality?.percent),
          itemLevel: _atLeast(item.itemLevel),
          runeSockets: _atLeast(_socketCount(item)),
          stats: [
            for (final match in matches.matched)
              _filter(
                match,
                disabled: match.modifier.kind == .rune,
                statIds: statIds,
              ),
          ],
        ),
        unmatched: matches.unmatched,
        isBaseTypeKnown: baseType != null,
      );
    }

    return BuiltTradeQuery(
      query: TradeSearchQuery(type: baseType?.type ?? item.typeLine),
      isBaseTypeKnown: baseType != null,
    );
  }

  /// A switched-off minimum of [value], or null when the item has none.
  static RangeFilter? _atLeast(int? value) =>
      value == null ? null : RangeFilter(min: value, disabled: true);

  static int? _socketCount(ParsedItem item) =>
      item.sockets.isEmpty ? null : item.sockets.length;

  StatFilter _filter(
    MatchedStat match, {
    required bool disabled,
    required Set<String>? statIds,
  }) {
    final value = _itemValue(match.values);
    final bound = value == null ? null : _bound(value);
    return StatFilter(
      id: match.stat.id,
      text: match.stat.text,
      itemValue: value,
      min: bound != null && value! >= 0 ? bound : null,
      max: bound != null && value! < 0 ? bound : null,
      disabled: disabled,
      origin: _origin(match.stat.id, statIds),
    );
  }

  /// The origin choice for a stat matched as fractured or desecrated, such
  /// as `fractured.stat_1` with `explicit.stat_1`; null for other stats.
  static StatOrigin? _origin(String id, Set<String>? statIds) {
    final dot = id.indexOf('.');
    if (dot < 0) return null;
    final kind = ModifierOrigin.values.asNameMap()[id.substring(0, dot)];
    if (kind == null) return null;
    final anyId = 'explicit${id.substring(dot)}';
    if (statIds != null && !statIds.contains(anyId)) return null;
    return StatOrigin(kind: kind, originId: id, anyId: anyId);
  }

  /// The value the trade site compares: the single number, or the average
  /// of a range like `Adds 1 to 69`.
  static double? _itemValue(List<double> values) =>
      values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;

  /// [rollFraction] of [value], rounded toward zero so the bound never
  /// excludes the item itself: whole numbers stay whole, others keep one
  /// decimal.
  double _bound(double value) {
    final scaled = value * rollFraction;
    if (value == value.truncateToDouble()) {
      return scaled.truncateToDouble();
    }
    return (scaled * 10).truncateToDouble() / 10;
  }
}
