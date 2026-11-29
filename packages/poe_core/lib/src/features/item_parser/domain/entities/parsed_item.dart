import 'package:freezed_annotation/freezed_annotation.dart';

part 'parsed_item.freezed.dart';

/// An item as read from the game's advanced item copy (Ctrl+Alt+C).
///
/// Only what the text states is recorded; nothing is looked up. Lines the
/// parser does not understand are kept in [unparsedLines] and [textSections]
/// instead of failing the parse.
@freezed
abstract class ParsedItem with _$ParsedItem {
  /// Creates a parsed item.
  const factory({
    /// The `Rarity:` value.
    required ItemRarity rarity,

    /// The last name line: the base type for rare and unique items, the full
    /// magic name for magic items, and the item itself otherwise.
    required String typeLine,

    /// The `Item Class:` value, such as `Rings`. Null when the copy has none.
    String? itemClass,

    /// The first name line of a rare or unique item, such as `Glyph Core`.
    String? name,

    /// The `Item Level:` value.
    int? itemLevel,

    /// The `Quality:` line, if any.
    ItemQuality? quality,

    /// The `Requires:` lines, merged.
    @Default(ItemRequirements()) ItemRequirements requirements,

    /// The `Stack Size:` value, for stackable items.
    StackSize? stackSize,

    /// One entry per socket, as shown on the `Sockets:` line (`S`, `G`).
    @Default(<String>[]) List<String> sockets,

    /// `Key: value` lines that are not handled by a dedicated field, such as
    /// `Armour: 64` or `Critical Hit Chance: 5.00%`, in their order.
    @Default(<ItemProperty>[]) List<ItemProperty> properties,

    /// Skills from `Grants Skill:` lines, such as `Level 19 Galvanic Field`.
    @Default(<String>[]) List<String> grantedSkills,

    /// Every modifier, in the order shown: enhancements, runes, implicits,
    /// then explicit, unique, crafted and desecrated modifiers.
    @Default(<ItemModifier>[]) List<ItemModifier> modifiers,

    /// Whether the item is corrupted.
    @Default(false) bool isCorrupted,

    /// Whether the item is mirrored.
    @Default(false) bool isMirrored,

    /// Whether the item has the `Fractured Item` line.
    @Default(false) bool isFractured,

    /// Whether the item is unidentified.
    @Default(false) bool isUnidentified,

    /// The text after `Note: `, such as a `~b/o 10 chaos` price note.
    String? note,

    /// Whole sections with no recognised line: descriptions, flavour text
    /// and usage hints. Each entry is one section, lines joined with `\n`.
    @Default(<String>[]) List<String> textSections,

    /// Lines the parser did not recognise inside sections it otherwise
    /// understood.
    @Default(<String>[]) List<String> unparsedLines,
  }) = _ParsedItem;
}

/// The value of the `Rarity:` line.
enum ItemRarity {
  /// `Rarity: Normal`.
  normal,

  /// `Rarity: Magic`.
  magic,

  /// `Rarity: Rare`.
  rare,

  /// `Rarity: Unique`.
  unique,

  /// `Rarity: Currency`: currency, runes, idols, omens, uncut gems.
  currency,

  /// `Rarity: Gem`: skill, support and meta gems.
  gem,

  /// A rarity this parser does not know.
  unknown,
}

/// The `Quality:` line, such as `Quality (Caster Modifiers): +40%`.
@freezed
abstract class ItemQuality with _$ItemQuality {
  /// Creates a quality value.
  const factory({
    /// The percentage, such as 20 for `+20%`.
    required int percent,

    /// What the quality improves, such as `Caster Modifiers`. Null for plain
    /// `Quality:`.
    String? kind,
  }) = _ItemQuality;
}

/// The item's requirements, merged from its `Requires` lines.
@freezed
abstract class ItemRequirements with _$ItemRequirements {
  /// Creates requirements.
  const factory({
    /// Required character level.
    int? level,

    /// Required Strength.
    int? strength,

    /// Required Dexterity.
    int? dexterity,

    /// Required Intelligence.
    int? intelligence,

    /// Requirements without a dedicated field, as written, such as
    /// `Crossbow` or `852 Hiveblood`.
    @Default(<String>[]) List<String> other,
  }) = _ItemRequirements;
}

/// The `Stack Size:` value, such as `17/20`.
@freezed
abstract class StackSize with _$StackSize {
  /// Creates a stack size.
  const factory({required int current, required int max}) =
      _StackSize;
}

/// A `Key: value` line, such as `Physical Damage: 59-188 (augmented)`.
@freezed
abstract class ItemProperty with _$ItemProperty {
  /// Creates a property.
  const factory({
    /// The text before `: `.
    required String name,

    /// The text after `: `, without an `(augmented)` marker.
    required String value,

    /// Whether the value was marked `(augmented)`, that is, changed by the
    /// item's modifiers or quality.
    @Default(false) bool isAugmented,
  }) = _ItemProperty;
}

/// The kind of a modifier, from its `{ ... }` header or its line marker.
enum ModifierKind {
  /// `{ Implicit Modifier }`.
  implicit,

  /// `{ Prefix Modifier "..." }`.
  prefix,

  /// `{ Suffix Modifier "..." }`.
  suffix,

  /// `{ Unique Modifier }`.
  unique,

  /// `{ Enhancement }`, such as an anoint.
  enhancement,

  /// A line marked `(rune)`: the effect of a socketed rune or idol.
  rune,

  /// A header this parser does not know. The header text is in
  /// [ItemModifier.header].
  unknown,
}

/// One modifier: its header details and the stat lines under it.
@freezed
abstract class ItemModifier with _$ItemModifier {
  /// Creates a modifier.
  const factory({
    /// Implicit, prefix, suffix, and so on.
    required ModifierKind kind,

    /// The stat lines of this modifier. Hybrid modifiers have more than one.
    required List<ModifierLine> lines,

    /// The affix name, such as `Chalybeous` or `of the Wizard`.
    String? name,

    /// The tier, where 1 is the best.
    int? tier,

    /// The tags after the header's dash, such as `Elemental`, `Fire`.
    @Default(<String>[]) List<String> tags,

    /// Whether the modifier is fractured.
    @Default(false) bool isFractured,

    /// Whether the modifier is desecrated.
    @Default(false) bool isDesecrated,

    /// Whether the modifier is crafted.
    @Default(false) bool isCrafted,

    /// The boost from catalyst quality, such as 20 for `— 20% Increased`.
    int? qualityIncreasePercent,

    /// The header text between the braces, as written. Null for rune lines.
    String? header,
  }) = _ItemModifier;
}

/// One stat line of a modifier.
@freezed
abstract class ModifierLine with _$ModifierLine {
  /// Creates a modifier line.
  const factory({
    /// The line as the game shows it without the advanced copy: roll ranges
    /// and markers removed, such as `+120 to maximum Mana`.
    required String text,

    /// The rolled values that have a range, in order.
    @Default(<RolledValue>[]) List<RolledValue> values,

    /// Whether the line ends in `— Unscalable Value`: quality and other
    /// increases do not change it.
    @Default(false) bool isUnscalable,
  }) = _ModifierLine;
}

/// A rolled number and the range it can roll in, such as `120(105-124)`.
@freezed
abstract class RolledValue with _$RolledValue {
  /// Creates a rolled value.
  const factory({
    required double value,
    required double min,
    required double max,
  }) = _RolledValue;
}
