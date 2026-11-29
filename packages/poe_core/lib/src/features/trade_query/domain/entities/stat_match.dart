import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';

part 'stat_match.freezed.dart';

/// The trade stats matched to an item's modifier lines.
@freezed
abstract class StatMatchResult with _$StatMatchResult {
  /// Creates a match result.
  const factory({
    /// One entry per modifier line that matched a trade stat, in item order.
    required List<MatchedStat> matched,

    /// Modifier lines that matched no trade stat, in item order.
    required List<UnmatchedLine> unmatched,
  }) = _StatMatchResult;
}

/// A modifier line and the trade stat it matched.
@freezed
abstract class MatchedStat with _$MatchedStat {
  /// Creates a matched stat.
  const factory({
    /// The trade stat, such as `explicit.stat_1050105434`
    /// `# to maximum Mana`.
    required TradeStat stat,

    /// The modifier the line belongs to.
    required ItemModifier modifier,

    /// The matched line.
    required ModifierLine line,

    /// The line's numbers in the trade stat's terms, in order: negative
    /// for a value written with `-`, and negated when [isNegated].
    required List<double> values,

    /// Whether the line matched the opposite wording, such as `reduced`
    /// for a trade stat written as `increased`, so [values] were negated.
    @Default(false) bool isNegated,
  }) = _MatchedStat;
}

/// A modifier line with no matching trade stat.
@freezed
abstract class UnmatchedLine with _$UnmatchedLine {
  /// Creates an unmatched line.
  const factory({
    /// The modifier the line belongs to.
    required ItemModifier modifier,

    /// The line.
    required ModifierLine line,
  }) = _UnmatchedLine;
}
