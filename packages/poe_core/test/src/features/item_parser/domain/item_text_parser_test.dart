import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

const _parser = ItemTextParser();

ParsedItem _parse(List<String> lines) => _parser.parse(lines.join('\r\n'));

void main() {
  group('header', () {
    test('rare items have a name and a base type', () {
      final item = _parse([
        'Item Class: Crossbows',
        'Rarity: Rare',
        'Glyph Core',
        'Siege Crossbow',
      ]);

      expect(item.itemClass, 'Crossbows');
      expect(item.rarity, ItemRarity.rare);
      expect(item.name, 'Glyph Core');
      expect(item.typeLine, 'Siege Crossbow');
    });

    test('magic and currency items have one name line', () {
      final item = _parse([
        'Item Class: Wands',
        'Rarity: Magic',
        'Chalybeous Galvanic Wand of the Wizard',
      ]);

      expect(item.name, isNull);
      expect(item.typeLine, 'Chalybeous Galvanic Wand of the Wizard');
    });

    test('a missing Item Class line is allowed', () {
      final item = _parse(['Rarity: Gem', 'Cast on Dodge']);

      expect(item.itemClass, isNull);
      expect(item.rarity, ItemRarity.gem);
    });

    test('an unknown rarity is kept as unknown', () {
      expect(
        _parse(['Rarity: Sanctified', 'Thing']).rarity,
        ItemRarity.unknown,
      );
    });

    test('text without a Rarity line is not an item', () {
      expect(
        () => _parser.parse('hello world'),
        throwsA(isA<ItemParseException>()),
      );
    });
  });

  group('modifier headers', () {
    ItemModifier single(String header, List<String> lines) => _parse([
      'Rarity: Rare',
      'Name',
      'Base',
      '--------',
      '{ $header }',
      ...lines,
    ]).modifiers.single;

    test('prefix with name, tier and tags', () {
      final mod = single('Prefix Modifier "Chalybeous" (Tier: 3) — Mana', [
        '+120(105-124) to maximum Mana',
      ]);

      expect(mod.kind, ModifierKind.prefix);
      expect(mod.name, 'Chalybeous');
      expect(mod.tier, 3);
      expect(mod.tags, ['Mana']);
    });

    test('fractured suffix with a catalyst quality increase', () {
      final mod = single(
        'Fractured Suffix Modifier "of the Sorcerer" (Tier: 1) '
        '— Caster, Gem — 40% Increased',
        ['+3 to Level of all Spell Skills'],
      );

      expect(mod.kind, ModifierKind.suffix);
      expect(mod.isFractured, isTrue);
      expect(mod.tags, ['Caster', 'Gem']);
      expect(mod.qualityIncreasePercent, 40);
    });

    test('fractured crafted prefix without a tier', () {
      final mod = single(
        'Fractured Crafted Prefix Modifier "Verisium" — Mana',
        ['+184(142-188) to maximum Mana', '+1 to Level of all Spell Skills'],
      );

      expect(mod.isFractured, isTrue);
      expect(mod.isCrafted, isTrue);
      expect(mod.isDesecrated, isFalse);
      expect(mod.tier, isNull);
      expect(mod.lines.map((l) => l.text), [
        '+184 to maximum Mana',
        '+1 to Level of all Spell Skills',
      ]);
    });

    test('desecrated modifier', () {
      final mod = single(
        'Desecrated Prefix Modifier "Gentian" (Tier: 5) — Mana — 20% Increased',
        ['+100(90-104) to maximum Mana'],
      );

      expect(mod.isDesecrated, isTrue);
      expect(mod.qualityIncreasePercent, 20);
    });

    test('implicit, unique and enhancement', () {
      final item = _parse([
        'Rarity: Unique',
        'Name',
        'Base',
        '--------',
        '{ Enhancement }',
        'Allocates Paragon — Unscalable Value',
        '--------',
        '{ Implicit Modifier — Chaos, Resistance }',
        '+9(7-13)% to Chaos Resistance',
        '--------',
        '{ Unique Modifier — Mana }',
        '20(15-30)% increased Mana Regeneration Rate',
      ]);

      expect(item.modifiers.map((m) => m.kind), [
        ModifierKind.enhancement,
        ModifierKind.implicit,
        ModifierKind.unique,
      ]);
      expect(item.modifiers[1].tags, ['Chaos', 'Resistance']);
    });

    test('an unknown header is kept, not thrown', () {
      final mod = single('Sanctified Modifier', ['Something']);

      expect(mod.kind, ModifierKind.unknown);
      expect(mod.header, 'Sanctified Modifier');
      expect(mod.lines.single.text, 'Something');
    });
  });

  group('modifier lines', () {
    test('rolled values become plain numbers with their ranges', () {
      final line = ItemTextParser.parseModifierLine(
        'Adds 1(1-4) to 69(60-71) Lightning damage to Attacks',
      );

      expect(line.text, 'Adds 1 to 69 Lightning damage to Attacks');
      expect(line.values, const [
        RolledValue(value: 1, min: 1, max: 4),
        RolledValue(value: 69, min: 60, max: 71),
      ]);
    });

    test('decimal values', () {
      final line = ItemTextParser.parseModifierLine(
        'Allies in your Presence Regenerate 32.5(29.1-33) Life per second',
      );

      expect(
        line.values.single,
        const RolledValue(value: 32.5, min: 29.1, max: 33),
      );
    });

    test('ranges written high to low are stored low to high', () {
      final line = ItemTextParser.parseModifierLine(
        'Players have 30(30-25)% less Cooldown Recovery Rate',
      );

      expect(line.text, 'Players have 30% less Cooldown Recovery Rate');
      expect(
        line.values.single,
        const RolledValue(value: 30, min: 25, max: 30),
      );
    });

    test('Unscalable Value marker', () {
      final line = ItemTextParser.parseModifierLine(
        'Reflects opposite Ring — Unscalable Value',
      );

      expect(line.text, 'Reflects opposite Ring');
      expect(line.isUnscalable, isTrue);
    });

    test('rune lines are rune modifiers', () {
      final item = _parse([
        'Rarity: Rare',
        'Name',
        'Base',
        '--------',
        '18% increased Armour, Evasion and Energy Shield (rune)',
        '5% increased maximum Mana (rune)',
      ]);

      expect(item.modifiers.map((m) => m.kind), [
        ModifierKind.rune,
        ModifierKind.rune,
      ]);
      expect(
        item.modifiers.first.lines.single.text,
        '18% increased Armour, Evasion and Energy Shield',
      );
    });
  });

  group('properties and requirements', () {
    test('level and attributes, with augmented and unmet markers', () {
      final item = _parse([
        'Rarity: Gem',
        'Cast on Dodge',
        '--------',
        'Requires: Level 78, 75 (unmet) Dex, 75 (augmented) Int',
      ]);

      expect(
        item.requirements,
        const ItemRequirements(level: 78, dexterity: 75, intelligence: 75),
      );
    });

    test('other requirements, with or without a colon', () {
      final item = _parse([
        'Rarity: Currency',
        'Lavish Wombgift',
        '--------',
        'Item Level: 80',
        'Requires 852 Hiveblood',
        '--------',
        'Requires: Crossbow',
      ]);

      expect(item.itemLevel, 80);
      expect(item.requirements.other, ['852 Hiveblood', 'Crossbow']);
    });

    test('quality, stack size, sockets and properties', () {
      final item = _parse([
        'Rarity: Rare',
        'Name',
        'Base',
        '--------',
        'Quality (Caster Modifiers): +40% (augmented)',
        'Physical Damage: 59-188 (augmented)',
        'Critical Hit Chance: 5.00%',
        '--------',
        'Stack Size: 161/20',
        '--------',
        'Sockets: S S ',
      ]);

      expect(
        item.quality,
        const ItemQuality(percent: 40, kind: 'Caster Modifiers'),
      );
      expect(item.properties, const [
        ItemProperty(
          name: 'Physical Damage',
          value: '59-188',
          isAugmented: true,
        ),
        ItemProperty(name: 'Critical Hit Chance', value: '5.00%'),
      ]);
      expect(item.stackSize, const StackSize(current: 161, max: 20));
      expect(item.sockets, ['S', 'S']);
    });
  });

  group('flags, notes and text', () {
    test('corrupted, mirrored, fractured, unidentified and note', () {
      final item = _parse([
        'Rarity: Rare',
        'Name',
        'Base',
        '--------',
        'Unidentified',
        '--------',
        'Fractured Item',
        '--------',
        'Corrupted',
        '--------',
        'Mirrored',
        '--------',
        'Note: ~b/o 10 chaos',
      ]);

      expect(item.isUnidentified, isTrue);
      expect(item.isFractured, isTrue);
      expect(item.isCorrupted, isTrue);
      expect(item.isMirrored, isTrue);
      expect(item.note, '~b/o 10 chaos');
    });

    test('unrecognised sections are text; stray lines are unparsed', () {
      final item = _parse([
        'Rarity: Currency',
        'Adept Rune',
        '--------',
        'Stack Size: 2/10',
        'Rune',
        '--------',
        'Place into an empty Augment Socket.',
        'Shift click to unstack.',
      ]);

      expect(item.unparsedLines, ['Rune']);
      expect(item.textSections, [
        'Place into an empty Augment Socket.\nShift click to unstack.',
      ]);
    });
  });

  group(ParseItemText, () {
    test('parses with the default parser', () {
      final item = const ParseItemText()('Rarity: Currency\nVaal Orb');

      expect(item.typeLine, 'Vaal Orb');
    });
  });
}
