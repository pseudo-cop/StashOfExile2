import 'dart:convert';

import 'package:poe_core/poe_core.dart';

/// Readable JSON of [item] for golden files. Empty lists, nulls and false
/// flags are left out so each golden shows only what the item has.
String parsedItemJson(ParsedItem item) =>
    '${const JsonEncoder.withIndent('  ').convert(_item(item))}\n';

Map<String, Object?> _item(ParsedItem item) => _compact({
  'itemClass': item.itemClass,
  'rarity': item.rarity.name,
  'name': item.name,
  'typeLine': item.typeLine,
  'itemLevel': item.itemLevel,
  'quality': item.quality == null
      ? null
      : _compact({
          'percent': item.quality!.percent,
          'kind': item.quality!.kind,
        }),
  'requirements': _compact({
    'level': item.requirements.level,
    'strength': item.requirements.strength,
    'dexterity': item.requirements.dexterity,
    'intelligence': item.requirements.intelligence,
    'other': item.requirements.other,
  }),
  'stackSize': item.stackSize == null
      ? null
      : '${item.stackSize!.current}/${item.stackSize!.max}',
  'sockets': item.sockets,
  'properties': [
    for (final p in item.properties)
      '${p.name}: ${p.value}${p.isAugmented ? ' (augmented)' : ''}',
  ],
  'grantedSkills': item.grantedSkills,
  'modifiers': [for (final m in item.modifiers) _modifier(m)],
  'isCorrupted': item.isCorrupted,
  'isMirrored': item.isMirrored,
  'isFractured': item.isFractured,
  'isUnidentified': item.isUnidentified,
  'note': item.note,
  'textSections': item.textSections,
  'unparsedLines': item.unparsedLines,
});

Map<String, Object?> _modifier(ItemModifier m) => _compact({
  'kind': m.kind.name,
  'name': m.name,
  'tier': m.tier,
  'tags': m.tags,
  'isFractured': m.isFractured,
  'isDesecrated': m.isDesecrated,
  'isCrafted': m.isCrafted,
  'qualityIncreasePercent': m.qualityIncreasePercent,
  'lines': [for (final l in m.lines) _line(l)],
});

Object _line(ModifierLine l) {
  if (l.values.isEmpty && !l.isUnscalable) return l.text;
  return _compact({
    'text': l.text,
    'values': [
      for (final v in l.values)
        '${_num(v.value)} (${_num(v.min)}-${_num(v.max)})',
    ],
    'isUnscalable': l.isUnscalable,
  });
}

String _num(double n) =>
    n == n.roundToDouble() ? n.toInt().toString() : n.toString();

Map<String, Object?> _compact(Map<String, Object?> map) => {
  for (final MapEntry(:key, :value) in map.entries)
    if (value != null &&
        value != false &&
        !(value is List && value.isEmpty) &&
        !(value is Map && value.isEmpty))
      key: value,
};
