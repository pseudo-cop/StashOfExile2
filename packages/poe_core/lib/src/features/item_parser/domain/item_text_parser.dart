import 'package:logging/logging.dart';
import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/item_parser/domain/item_parse_exception.dart';

/// Parses the game's advanced item copy (Ctrl+Alt+C) into a [ParsedItem].
///
/// Fail-soft: the game's item text changes between patches, so lines and
/// sections it does not recognise are recorded on the result
/// ([ParsedItem.unparsedLines], [ParsedItem.textSections]) instead of
/// throwing. Only text that is not an item at all throws.
class ItemTextParser {
  /// Creates a parser.
  const new();

  static final _log = Logger('item_parser');

  static const _separator = '--------';

  /// Parses [text].
  ///
  /// Throws an [ItemParseException] when [text] has no `Rarity:` line in its
  /// first section, which every item copy has.
  ParsedItem parse(String text) {
    final sections = _splitSections(text);
    final item = _ItemBuilder();
    _parseHeader(sections.first, item);
    for (final section in sections.skip(1)) {
      if (section.any(_isModifierHeader)) {
        _parseModifierSection(section, item);
      } else {
        _parseSection(section, item);
      }
    }
    if (item.unparsedLines.isNotEmpty) {
      _log.fine('Unparsed lines: ${item.unparsedLines}');
    }
    return item.build();
  }

  static List<List<String>> _splitSections(String text) {
    final sections = <List<String>>[[]];
    for (final line in text.replaceAll('\r\n', '\n').trim().split('\n')) {
      if (line.trim() == _separator) {
        sections.add([]);
      } else if (line.trim().isNotEmpty) {
        sections.last.add(line.trimRight());
      }
    }
    return [
      for (final section in sections)
        if (section.isNotEmpty) section,
    ];
  }

  // Header: `Item Class:`, `Rarity:`, then one or two name lines.

  static void _parseHeader(List<String> header, _ItemBuilder item) {
    final nameLines = <String>[];
    for (final line in header) {
      if (line.startsWith('Item Class: ')) {
        item.itemClass = line.substring('Item Class: '.length);
      } else if (line.startsWith('Rarity: ')) {
        item.rarity = _rarity(line.substring('Rarity: '.length));
      } else {
        nameLines.add(line);
      }
    }
    if (item.rarity == null) {
      throw const ItemParseException('No "Rarity:" line: not an item copy.');
    }
    if (nameLines.isEmpty) {
      throw const ItemParseException('No name line after "Rarity:".');
    }
    item.typeLine = nameLines.last;
    if (nameLines.length >= 2) item.name = nameLines.first;
    if (nameLines.length > 2) {
      item.unparsedLines.addAll(nameLines.sublist(1, nameLines.length - 1));
    }
  }

  static ItemRarity _rarity(String value) => switch (value) {
    'Normal' => .normal,
    'Magic' => .magic,
    'Rare' => .rare,
    'Unique' => .unique,
    'Currency' => .currency,
    'Gem' => .gem,
    _ => .unknown,
  };

  // Sections without modifier headers.

  static void _parseSection(List<String> section, _ItemBuilder item) {
    final leftovers = <String>[];
    var recognisedAny = false;
    for (final line in section) {
      if (_parseLine(line, item)) {
        recognisedAny = true;
      } else {
        leftovers.add(line);
      }
    }
    if (recognisedAny) {
      item.unparsedLines.addAll(leftovers);
    } else {
      item.textSections.add(section.join('\n'));
    }
  }

  static final _itemLevel = RegExp(r'^Item Level: (\d+)$');
  static final _stackSize = RegExp(r'^Stack Size: (\d+)/(\d+)$');
  static final _quality = RegExp(r'^Quality(?: \((.+)\))?: \+(\d+)%');
  static final _property = RegExp(r'^([A-Z][^:]{0,40}): (.+)$');
  static const _augmented = ' (augmented)';
  static const _runeMarker = ' (rune)';

  /// Records [line] on [item]. Returns false when the line is not
  /// recognised.
  static bool _parseLine(String line, _ItemBuilder item) {
    switch (line) {
      case 'Corrupted':
        item.isCorrupted = true;
        return true;
      case 'Mirrored':
        item.isMirrored = true;
        return true;
      case 'Fractured Item':
        item.isFractured = true;
        return true;
      case 'Unidentified':
        item.isUnidentified = true;
        return true;
    }
    if (line.startsWith('Note: ')) {
      item.note = line.substring('Note: '.length);
      return true;
    }
    if (_itemLevel.firstMatch(line) case final match?) {
      item.itemLevel = int.parse(match[1]!);
      return true;
    }
    if (_stackSize.firstMatch(line) case final match?) {
      item.stackSize = StackSize(
        current: int.parse(match[1]!),
        max: int.parse(match[2]!),
      );
      return true;
    }
    if (_quality.firstMatch(line) case final match?) {
      item.quality = ItemQuality(percent: int.parse(match[2]!), kind: match[1]);
      return true;
    }
    if (line.startsWith('Sockets: ')) {
      item.sockets.addAll(
        line.substring('Sockets: '.length).split(' ').where((s) => s != ''),
      );
      return true;
    }
    if (line.startsWith('Requires: ')) {
      _parseRequirements(line.substring('Requires: '.length), item);
      return true;
    }
    if (line.startsWith('Requires ')) {
      _parseRequirements(line.substring('Requires '.length), item);
      return true;
    }
    if (line.startsWith('Grants Skill: ')) {
      item.grantedSkills.add(line.substring('Grants Skill: '.length));
      return true;
    }
    if (line.endsWith(_runeMarker)) {
      final text = line.substring(0, line.length - _runeMarker.length);
      item.modifiers.add(
        ItemModifier(
          kind: .rune,
          lines: [ModifierLine(text: text)],
        ),
      );
      return true;
    }
    if (_property.firstMatch(line) case final match?) {
      final value = match[2]!;
      final isAugmented = value.endsWith(_augmented);
      item.properties.add(
        ItemProperty(
          name: match[1]!,
          value: isAugmented
              ? value.substring(0, value.length - _augmented.length)
              : value,
          isAugmented: isAugmented,
        ),
      );
      return true;
    }
    return false;
  }

  static final _levelRequirement = RegExp(r'^Level (\d+)$');
  static final _attributeRequirement = RegExp(
    r'^(\d+)(?: \((?:augmented|unmet)\))? (Str|Dex|Int)$',
  );

  static void _parseRequirements(String text, _ItemBuilder item) {
    for (final part in text.split(', ')) {
      if (_levelRequirement.firstMatch(part) case final match?) {
        item.level = int.parse(match[1]!);
      } else if (_attributeRequirement.firstMatch(part) case final match?) {
        final value = int.parse(match[1]!);
        switch (match[2]) {
          case 'Str':
            item.strength = value;
          case 'Dex':
            item.dexterity = value;
          case _:
            item.intelligence = value;
        }
      } else {
        item.otherRequirements.add(part);
      }
    }
  }

  // Sections with `{ ... }` modifier headers.

  static bool _isModifierHeader(String line) =>
      line.startsWith('{ ') && line.endsWith(' }');

  static void _parseModifierSection(List<String> section, _ItemBuilder item) {
    _HeaderInfo? header;
    var lines = <ModifierLine>[];

    void flush() {
      if (header case final h?) {
        item.modifiers.add(h.toModifier(lines));
      }
    }

    for (final line in section) {
      if (_isModifierHeader(line)) {
        flush();
        header = _HeaderInfo.parse(line.substring(2, line.length - 2));
        lines = [];
      } else if (header != null) {
        lines.add(parseModifierLine(line));
      } else {
        item.unparsedLines.add(line);
      }
    }
    flush();
  }

  static final _rolledValue = RegExp(
    r'(\d+(?:\.\d+)?)\((-?\d+(?:\.\d+)?)-(-?\d+(?:\.\d+)?)\)',
  );
  static const _unscalable = ' — Unscalable Value';

  /// Parses one stat line of a modifier, such as `+120(105-124) to maximum
  /// Mana`.
  ///
  /// Each `value(min-max)` becomes a [RolledValue] and is shown as `value` in
  /// [ModifierLine.text]. Ranges written high to low, as on "reduced" and
  /// "less" stats, are stored with [RolledValue.min] below
  /// [RolledValue.max].
  static ModifierLine parseModifierLine(String line) {
    var text = line;
    final isUnscalable = text.endsWith(_unscalable);
    if (isUnscalable) {
      text = text.substring(0, text.length - _unscalable.length);
    }
    final values = <RolledValue>[];
    text = text.replaceAllMapped(_rolledValue, (match) {
      final a = double.parse(match[2]!);
      final b = double.parse(match[3]!);
      values.add(
        RolledValue(
          value: double.parse(match[1]!),
          min: a < b ? a : b,
          max: a < b ? b : a,
        ),
      );
      return match[1]!;
    });
    return ModifierLine(text: text, values: values, isUnscalable: isUnscalable);
  }
}

/// What a `{ ... }` modifier header says.
class _HeaderInfo {
  new({
    required this.raw,
    required this.kind,
    this.name,
    this.tier,
    this.tags = const [],
    this.isFractured = false,
    this.isDesecrated = false,
    this.isCrafted = false,
    this.qualityIncreasePercent,
  });

  /// Parses the text between the braces, such as
  /// `Fractured Suffix Modifier "of the Sorcerer" (Tier: 1) — Caster, Gem —
  /// 40% Increased`.
  factory parse(String raw) {
    final parts = raw.split(' — ');
    var tags = const <String>[];
    int? qualityIncrease;
    for (final part in parts.skip(1)) {
      if (_qualityIncrease.firstMatch(part) case final match?) {
        qualityIncrease = int.parse(match[1]!);
      } else {
        tags = part.split(', ');
      }
    }

    final head = parts.first;
    if (head == 'Enhancement') {
      return _HeaderInfo(raw: raw, kind: .enhancement, tags: tags);
    }
    final match = _head.firstMatch(head);
    if (match == null) {
      return _HeaderInfo(raw: raw, kind: .unknown, tags: tags);
    }
    final flags = match[1]!;
    return _HeaderInfo(
      raw: raw,
      kind: switch (match[2]) {
        'Implicit' => .implicit,
        'Prefix' => .prefix,
        'Suffix' => .suffix,
        _ => .unique,
      },
      name: match[3],
      tier: match[4] == null ? null : int.parse(match[4]!),
      tags: tags,
      isFractured: flags.contains('Fractured '),
      isDesecrated: flags.contains('Desecrated '),
      isCrafted: flags.contains('Crafted '),
      qualityIncreasePercent: qualityIncrease,
    );
  }

  static final _qualityIncrease = RegExp(r'^(\d+)% Increased$');
  static final _head = RegExp(
    '^((?:(?:Fractured|Desecrated|Crafted) )*)'
    '(Implicit|Prefix|Suffix|Unique) Modifier'
    '(?: "([^"]*)")?'
    r'(?: \(Tier: (\d+)\))?$',
  );

  final String raw;
  final ModifierKind kind;
  final String? name;
  final int? tier;
  final List<String> tags;
  final bool isFractured;
  final bool isDesecrated;
  final bool isCrafted;
  final int? qualityIncreasePercent;

  ItemModifier toModifier(List<ModifierLine> lines) => ItemModifier(
    kind: kind,
    lines: lines,
    name: name,
    tier: tier,
    tags: tags,
    isFractured: isFractured,
    isDesecrated: isDesecrated,
    isCrafted: isCrafted,
    qualityIncreasePercent: qualityIncreasePercent,
    header: raw,
  );
}

/// Mutable state while parsing; [build] makes the immutable [ParsedItem].
class _ItemBuilder {
  String? itemClass;
  ItemRarity? rarity;
  String? name;
  String typeLine = '';
  int? itemLevel;
  ItemQuality? quality;
  int? level;
  int? strength;
  int? dexterity;
  int? intelligence;
  final otherRequirements = <String>[];
  StackSize? stackSize;
  final sockets = <String>[];
  final properties = <ItemProperty>[];
  final grantedSkills = <String>[];
  final modifiers = <ItemModifier>[];
  bool isCorrupted = false;
  bool isMirrored = false;
  bool isFractured = false;
  bool isUnidentified = false;
  String? note;
  final textSections = <String>[];
  final unparsedLines = <String>[];

  ParsedItem build() => ParsedItem(
    rarity: rarity ?? .unknown,
    typeLine: typeLine,
    itemClass: itemClass,
    name: name,
    itemLevel: itemLevel,
    quality: quality,
    requirements: ItemRequirements(
      level: level,
      strength: strength,
      dexterity: dexterity,
      intelligence: intelligence,
      other: otherRequirements,
    ),
    stackSize: stackSize,
    sockets: sockets,
    properties: properties,
    grantedSkills: grantedSkills,
    modifiers: modifiers,
    isCorrupted: isCorrupted,
    isMirrored: isMirrored,
    isFractured: isFractured,
    isUnidentified: isUnidentified,
    note: note,
    textSections: textSections,
    unparsedLines: unparsedLines,
  );
}
