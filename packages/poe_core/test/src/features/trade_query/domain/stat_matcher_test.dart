import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

/// Real stat texts from the trade site's data/stats endpoint.
const _stats = [
  TradeStat(
    id: 'explicit.stat_1050105434',
    text: '# to maximum Mana',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_frostbolt',
    text: '+# to Level of all Frostbolt Skills',
    category: 'explicit',
  ),
  TradeStat(
    id: 'fractured.stat_1050105434',
    text: '# to maximum Mana',
    category: 'fractured',
  ),
  TradeStat(
    id: 'desecrated.stat_3299347043',
    text: '# to maximum Life',
    category: 'desecrated',
  ),
  TradeStat(
    id: 'explicit.stat_3299347043',
    text: '# to maximum Life',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_803737631',
    text: '# to Accuracy Rating',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_691932474',
    text: '# to Accuracy Rating (Local)',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_armour',
    text: '# to Armour',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_3484657501',
    text: '# to Armour (Local)',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_1086147743',
    text: '#% increased Ignite Duration on Enemies',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_337935900',
    text: 'Monsters take #% reduced Extra Damage from Critical Hits',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_3452816629',
    text: '1% more Unarmed Damage per # Strength',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_57434274',
    text: '#% increased Experience gain',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_57434274',
    text: '#% increased Experience gain in Map',
    category: 'explicit',
  ),
  TradeStat(
    id: 'implicit.stat_1416292992',
    text: 'Has # Charm Slot',
    category: 'implicit',
  ),
  TradeStat(
    id: 'implicit.stat_irradiated',
    text: 'Adds Irradiated to a Map \n# use remaining',
    category: 'implicit',
  ),
  TradeStat(
    id: 'pseudo.pseudo_tablet_uses',
    text: '# uses remaining (Tablets)',
    category: 'pseudo',
  ),
  TradeStat(
    id: 'rune.stat_spirit_levels',
    text: '# to Spirit per 2 Levels',
    category: 'rune',
  ),
  TradeStat(
    id: 'enchant.stat_paragon',
    text: 'Allocates Paragon',
    category: 'enchant',
  ),
];

final _matcher = StatMatcher(_stats);

ItemModifier _mod(
  ModifierKind kind,
  List<String> lines, {
  bool isFractured = false,
  bool isDesecrated = false,
  bool isCrafted = false,
}) => ItemModifier(
  kind: kind,
  lines: [for (final line in lines) ItemTextParser.parseModifierLine(line)],
  isFractured: isFractured,
  isDesecrated: isDesecrated,
  isCrafted: isCrafted,
);

MatchedStat? _matchLine(ItemModifier modifier, {String? baseCategory}) =>
    _matcher.matchLine(
      modifier,
      modifier.lines.single,
      baseCategory: baseCategory,
    );

void main() {
  group('templates', () {
    test('numbers become # and keep their sign as values', () {
      final (mana, manaValues) = StatMatcher.templateOf('+120 to maximum Mana');
      expect(mana, '# to maximum Mana');
      expect(manaValues, [120]);

      final (spirit, spiritValues) = StatMatcher.templateOf(
        '-1 to Spirit per 2 Levels',
      );
      expect(spirit, '# to Spirit per # Levels');
      expect(spiritValues, [-1, 2]);
    });

    test('trade texts drop +# and fixed numbers the same way', () {
      expect(
        StatMatcher.normalizeTradeText('+# to Level of all Frostbolt Skills'),
        '# to Level of all Frostbolt Skills',
      );
      expect(
        StatMatcher.normalizeTradeText('1% more Unarmed Damage per # Strength'),
        '#% more Unarmed Damage per # Strength',
      );
    });
  });

  group(StatMatcher, () {
    test('matches a plain explicit line', () {
      final match = _matchLine(
        _mod(.prefix, ['+120(105-124) to maximum Mana']),
      );

      expect(match?.stat.id, 'explicit.stat_1050105434');
      expect(match?.values, [120]);
      expect(match?.isNegated, isFalse);
    });

    test('matches a trade text that keeps its +', () {
      expect(
        _matchLine(_mod(.suffix, ['+3 to Level of all Frostbolt Skills']))
            ?.stat
            .id,
        'explicit.stat_frostbolt',
      );
    });

    test('fractured and desecrated modifiers use their own groups', () {
      expect(
        _matchLine(_mod(.prefix, ['+90 to maximum Mana'], isFractured: true))
            ?.stat
            .id,
        'fractured.stat_1050105434',
      );
      expect(
        _matchLine(_mod(.prefix, ['+68 to maximum Life'], isDesecrated: true))
            ?.stat
            .id,
        'desecrated.stat_3299347043',
      );
    });

    test('a crafted modifier falls back to explicit when crafted lacks it', () {
      expect(
        _matchLine(_mod(.prefix, ['+68 to maximum Life'], isCrafted: true))
            ?.stat
            .id,
        'explicit.stat_3299347043',
      );
    });

    test('anoints match the enchant group', () {
      expect(
        _matchLine(_mod(.enhancement, ['Allocates Paragon']))?.stat.id,
        'enchant.stat_paragon',
      );
    });

    group('(Local) stats', () {
      test('weapons prefer every local stat', () {
        expect(
          _matchLine(
            _mod(.prefix, ['+50 to Accuracy Rating']),
            baseCategory: 'weapon',
          )?.stat.id,
          'explicit.stat_691932474',
        );
      });

      test('armour prefers local defences only', () {
        expect(
          _matchLine(
            _mod(.prefix, ['+88 to Armour']),
            baseCategory: 'armour',
          )?.stat.id,
          'explicit.stat_3484657501',
        );
        expect(
          _matchLine(
            _mod(.prefix, ['+50 to Accuracy Rating']),
            baseCategory: 'armour',
          )?.stat.id,
          'explicit.stat_803737631',
        );
      });

      test('other items use the global stat', () {
        expect(
          _matchLine(
            _mod(.prefix, ['+88 to Armour']),
            baseCategory: 'accessory',
          )?.stat.id,
          'explicit.stat_armour',
        );
        expect(
          _matchLine(_mod(.prefix, ['+50 to Accuracy Rating']))?.stat.id,
          'explicit.stat_803737631',
        );
      });
    });

    test('reduced matches the increased stat with a negated value', () {
      final match = _matchLine(
        _mod(.unique, ['73(75-60)% reduced Ignite Duration on Enemies']),
      );

      expect(match?.stat.id, 'explicit.stat_1086147743');
      expect(match?.values, [-73]);
      expect(match?.isNegated, isTrue);
    });

    test('a stat listed as reduced is matched as written', () {
      final match = _matchLine(
        _mod(.suffix, [
          'Monsters take 28(26-30)% reduced Extra Damage from Critical Hits',
        ]),
      );

      expect(match?.stat.id, 'explicit.stat_337935900');
      expect(match?.values, [28]);
      expect(match?.isNegated, isFalse);
    });

    test('plural wording matches the singular trade text', () {
      expect(
        _matchLine(_mod(.implicit, ['Has 3(1-3) Charm Slots']))?.stat.id,
        'implicit.stat_1416292992',
      );
    });

    test('fixed numbers in the trade text are matched', () {
      final match = _matchLine(
        _mod(.unique, ['1% more Unarmed Damage per 5 Strength']),
      );

      expect(match?.stat.id, 'explicit.stat_3452816629');
      expect(match?.values, [1, 5]);
    });

    test('rune lines use the rune group, with negative values', () {
      final match = _matchLine(_mod(.rune, ['-1 to Spirit per 2 Levels']));

      expect(match?.stat.id, 'rune.stat_spirit_levels');
      expect(match?.values, [-1, 2]);
    });

    test('one id with two wordings matches the right wording', () {
      expect(
        _matchLine(
          _mod(.prefix, ['17(12-18)% increased Experience gain in Map']),
        )?.stat.text,
        '#% increased Experience gain in Map',
      );
    });

    test('a two-line trade stat matches the joined modifier lines', () {
      final item = ParsedItem(
        rarity: .magic,
        typeLine: 'Irradiated Tablet',
        modifiers: [
          _mod(.implicit, ['Adds Irradiated to a Map', '10 uses remaining']),
        ],
      );

      final result = _matcher.match(item);

      expect(result.unmatched, isEmpty);
      expect(result.matched.single.stat.id, 'implicit.stat_irradiated');
      expect(result.matched.single.values, [10]);
    });

    test('a single uses-remaining line falls back to the pseudo stat', () {
      expect(
        _matchLine(_mod(.implicit, ['5 uses remaining']))?.stat.id,
        'pseudo.pseudo_tablet_uses',
      );
    });

    test('unmatched lines are returned, not thrown', () {
      final item = ParsedItem(
        rarity: .rare,
        typeLine: 'Ornate Greaves',
        modifiers: [
          _mod(.prefix, ['Desecrated Prefix']),
          _mod(.prefix, ['+64 to maximum Life']),
        ],
      );

      final result = _matcher.match(item);

      expect(result.matched.single.stat.id, 'explicit.stat_3299347043');
      expect(result.unmatched.single.line.text, 'Desecrated Prefix');
    });

    test('match uses the base type category for local stats', () {
      final item = ParsedItem(
        rarity: .rare,
        typeLine: 'Heavy Plate',
        modifiers: [
          _mod(.prefix, ['+88 to Armour']),
        ],
      );

      final result = _matcher.match(
        item,
        baseType: const TradeItemEntry(category: 'armour', type: 'Heavy Plate'),
      );

      expect(result.matched.single.stat.id, 'explicit.stat_3484657501');
    });
  });
}
