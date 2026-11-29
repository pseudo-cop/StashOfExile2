import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';

/// Finds the trade site's entry for a parsed item: the unique, or the base
/// type.
///
/// - Identified uniques by name and base type (current version before
///   legacy ones).
/// - Rare, normal and other items by their type line.
/// - Magic items, and normal items with a quality prefix such as
///   `Superior`, by the longest base type contained in the name at word
///   boundaries, so `Chalybeous Galvanic Wand of the Wizard` resolves to
///   `Galvanic Wand`.
class BaseTypeResolver {
  /// Builds the lookup tables from the trade site's item list.
  new(List<TradeItemEntry> items) {
    for (final item in items) {
      if (item.isUnique) {
        if (item.name case final name?) {
          final key = (name, item.type);
          final existing = _uniques[key];
          // Prefer the current version over a legacy one.
          if (existing == null || existing.discriminator != null) {
            _uniques[key] = item;
          }
        }
      } else {
        _bases.putIfAbsent(item.type, () => item);
      }
    }
    // Longest first, so the first contained type is the most specific.
    _basesByLength = _bases.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
  }

  final _uniques = <(String, String), TradeItemEntry>{};
  final _bases = <String, TradeItemEntry>{};
  late final List<String> _basesByLength;

  /// Returns the item's trade entry, or null when none matches.
  TradeItemEntry? resolve(ParsedItem item) {
    if (item.rarity == ItemRarity.unique) {
      if (item.name case final name?) {
        if (_uniques[(name, item.typeLine)] case final unique?) return unique;
      }
    }
    return resolveBaseType(item.typeLine);
  }

  /// Returns the base type entry for [typeLine], or null when none matches.
  TradeItemEntry? resolveBaseType(String typeLine) {
    if (_bases[typeLine] case final exact?) return exact;
    for (final type in _basesByLength) {
      if (_containsWord(typeLine, type)) return _bases[type];
    }
    return null;
  }

  static bool _containsWord(String text, String part) {
    var start = text.indexOf(part);
    while (start >= 0) {
      final end = start + part.length;
      final startsAtWord = start == 0 || text[start - 1] == ' ';
      final endsAtWord = end == text.length || text[end] == ' ';
      if (startsAtWord && endsAtWord) return true;
      start = text.indexOf(part, start + 1);
    }
    return false;
  }
}
