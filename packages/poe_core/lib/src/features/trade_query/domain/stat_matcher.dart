import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/stat_match.dart';

/// Matches an item's modifier lines to the trade site's stats.
///
/// A line such as `+120 to maximum Mana` becomes the template
/// `# to maximum Mana` and is looked up in the trade stat group that fits
/// its modifier (see [categoriesFor]). For each group it tries, in order:
///
/// 1. the exact template;
/// 2. the opposite wording (`reduced` / `increased`, `less` / `more`), with
///    the values negated;
/// 3. a loose form of both, without a trailing `(...)` qualifier such as
///    `(Local)` or `(Tablets)` and with plural words made singular
///    (`Charm Slots` → `Charm Slot`).
///
/// `(Local)` stats come first where they change the item itself: on
/// weapons every one (accuracy, attack speed, ...), on armour the defence
/// ones (Armour, Evasion, Energy Shield, Block). Elsewhere, and for the
/// other stats, the plain (global) stat is preferred.
///
/// Fail-soft: lines without a match are returned in
/// [StatMatchResult.unmatched]; nothing throws.
class StatMatcher {
  /// Indexes [stats] by group and normalised text.
  new(List<TradeStat> stats) {
    for (final stat in stats) {
      final key = normalizeTradeText(stat.text);
      (_exact[stat.category] ??= {}).putIfAbsent(key, () => []).add(stat);
      (_loose[stat.category] ??= {})
          .putIfAbsent(_looseKey(key), () => [])
          .add(stat);
    }
  }

  final _exact = <String, Map<String, List<TradeStat>>>{};
  final _loose = <String, Map<String, List<TradeStat>>>{};

  /// Matches every modifier line of [item].
  ///
  /// [baseType] is the item's trade entry (see `BaseTypeResolver`); its
  /// category decides which `(Local)` stats are preferred. Without it, plain
  /// stats are preferred.
  StatMatchResult match(ParsedItem item, {TradeItemEntry? baseType}) {
    final baseCategory = baseType?.category;
    final matched = <MatchedStat>[];
    final unmatched = <UnmatchedLine>[];
    for (final modifier in item.modifiers) {
      // Some trade stats span several lines, such as a tablet's
      // `Adds Irradiated to a Map` / `# use remaining`: try them joined.
      if (modifier.lines.length > 1) {
        final joined = matchLine(
          modifier,
          _joined(modifier.lines),
          baseCategory: baseCategory,
        );
        if (joined != null) {
          matched.add(joined);
          continue;
        }
      }
      for (final line in modifier.lines) {
        final match = matchLine(modifier, line, baseCategory: baseCategory);
        if (match == null) {
          unmatched.add(UnmatchedLine(modifier: modifier, line: line));
        } else {
          matched.add(match);
        }
      }
    }
    return StatMatchResult(matched: matched, unmatched: unmatched);
  }

  /// Matches one [line] of [modifier], or returns null. [baseCategory] is
  /// the item's trade category, such as `weapon` or `armour`.
  MatchedStat? matchLine(
    ItemModifier modifier,
    ModifierLine line, {
    String? baseCategory,
  }) {
    bool appliesLocally(TradeStat stat) =>
        _isLocal(stat) &&
        switch (baseCategory) {
          'weapon' => true,
          'armour' => _armourLocal.hasMatch(stat.text),
          _ => false,
        };
    final (template, values) = templateOf(line.text);
    final opposite = _oppositeWording(template);
    for (final category in categoriesFor(modifier)) {
      final exact = _exact[category] ?? const {};
      final loose = _loose[category] ?? const {};
      final attempts = <(List<TradeStat>?, bool)>[
        (loose[_looseKey(template)]?.where(appliesLocally).toList(), false),
        (exact[template], false),
        if (opposite != null) (exact[opposite], true),
        (loose[_looseKey(template)], false),
        if (opposite != null) (loose[_looseKey(opposite)], true),
      ];
      for (final (candidates, isNegated) in attempts) {
        if (candidates == null || candidates.isEmpty) continue;
        return MatchedStat(
          stat: candidates.firstWhere(
            (stat) => !_isLocal(stat) || appliesLocally(stat),
            orElse: () => candidates.first,
          ),
          modifier: modifier,
          line: line,
          values: [
            for (final v in values)
              if (isNegated) -v else v,
          ],
          isNegated: isNegated,
        );
      }
    }
    return null;
  }

  /// The trade stat groups to search for [modifier], best first.
  static List<String> categoriesFor(ItemModifier modifier) =>
      switch (modifier.kind) {
        // `# uses remaining (Tablets)` is only listed as a pseudo stat.
        .implicit => ['implicit', 'pseudo'],
        .enhancement => ['enchant'],
        .rune => ['rune'],
        .prefix || .suffix || .unique => [
          if (modifier.isFractured) 'fractured',
          if (modifier.isDesecrated) 'desecrated',
          if (modifier.isCrafted) 'crafted',
          'explicit',
        ],
        .unknown => ['explicit', 'implicit'],
      };

  static final _number = RegExp(r'([+-]?)(\d+(?:\.\d+)?)');

  /// Turns an item line into a trade-style template and its signed numbers:
  /// `+120 to maximum Mana` → (`# to maximum Mana`, [120]).
  static (String, List<double>) templateOf(String text) {
    final values = <double>[];
    final template = text.replaceAllMapped(_number, (match) {
      final value = double.parse(match[2]!);
      values.add(match[1] == '-' ? -value : value);
      return '#';
    });
    return (template, values);
  }

  /// Normalises a trade stat text the way [templateOf] writes templates:
  /// `+#` becomes `#`, numbers written into the text become `#` too
  /// (`1% more Unarmed Damage per # Strength`), and lines are trimmed.
  static String normalizeTradeText(String text) {
    final lines = text.split('\n').map((line) => line.trim()).join('\n');
    return templateOf(lines.replaceAll('+#', '#')).$1;
  }

  static ModifierLine _joined(List<ModifierLine> lines) => ModifierLine(
    text: lines.map((line) => line.text).join('\n'),
    values: [for (final line in lines) ...line.values],
    isUnscalable: lines.any((line) => line.isUnscalable),
  );

  static final _qualifier = RegExp(r' \([^)]*\)$');
  static final _word = RegExp('[A-Za-z]{3,}');
  static final _esPlural = RegExp(r'(x|ch|sh|ss)es$');

  static String _looseKey(String key) => key
      .replaceFirst(_qualifier, '')
      .replaceAllMapped(_word, (m) => _singular(m[0]!));

  /// `Slots` → `Slot`, `Strongboxes` → `Strongbox`, `Charges` → `Charge`;
  /// `Glass` stays.
  static String _singular(String word) {
    if (_esPlural.hasMatch(word)) return word.substring(0, word.length - 2);
    if (word.endsWith('s') && !word.endsWith('ss')) {
      return word.substring(0, word.length - 1);
    }
    return word;
  }

  static const _opposites = {
    'reduced': 'increased',
    'increased': 'reduced',
    'less': 'more',
    'more': 'less',
  };
  static final _oppositeWord = RegExp(r'\b(reduced|increased|less|more)\b');

  static String? _oppositeWording(String template) {
    if (!_oppositeWord.hasMatch(template)) return null;
    return template.replaceAllMapped(_oppositeWord, (m) => _opposites[m[1]]!);
  }

  static bool _isLocal(TradeStat stat) => stat.text.endsWith(' (Local)');

  static final _armourLocal = RegExp('Armour|Evasion|Energy Shield|Block');
}
