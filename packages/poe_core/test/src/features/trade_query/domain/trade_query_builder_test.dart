import 'dart:io';

import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

const _parser = ItemTextParser();

ParsedItem _fixture(String name) =>
    _parser.parse(File('../../test_data/items/$name.txt').readAsStringSync());

/// Real trade stats (from `/api/trade2/data/stats`) for the boots and
/// sceptre fixtures.
const _stats = [
  TradeStat(
    id: 'explicit.stat_3984865854',
    text: '#% increased Spirit',
    category: 'explicit',
  ),
  TradeStat(
    id: 'fractured.stat_3984865854',
    text: '#% increased Spirit',
    category: 'fractured',
  ),
  TradeStat(
    id: 'explicit.stat_1050105434',
    text: '# to maximum Mana',
    category: 'explicit',
  ),
  TradeStat(
    id: 'fractured.stat_1050105434',
    text: '# to maximum Mana',
    category: 'fractured',
  ),
  TradeStat(
    id: 'explicit.stat_2854751904',
    text: 'Allies in your Presence deal # to # added Attack Lightning Damage',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_2250533757',
    text: '#% increased Movement Speed',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_3372524247',
    text: '#% to Fire Resistance',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_99927264',
    text: '#% reduced Shock duration on you',
    category: 'explicit',
  ),
  TradeStat(
    id: 'explicit.stat_1671376347',
    text: '#% to Lightning Resistance',
    category: 'explicit',
  ),
];

const _items = [
  TradeItemEntry(category: 'armour', type: 'Cryptic Leggings'),
  TradeItemEntry(category: 'weapon', type: 'Shrine Sceptre'),
  TradeItemEntry(category: 'accessory', type: 'Ring'),
  TradeItemEntry(
    category: 'accessory',
    type: 'Ring',
    name: "Kalandra's Touch",
    isUnique: true,
  ),
];

final _data = StatData(
  stats: _stats,
  items: _items,
  leagues: const [],
  fetchedAt: DateTime.utc(2026, 11, 29),
);

MatchedStat _match(
  List<double> values, {
  ModifierKind kind = ModifierKind.suffix,
  String id = 'explicit.x',
}) => MatchedStat(
  stat: TradeStat(id: id, text: 'text', category: 'explicit'),
  modifier: ItemModifier(kind: kind, lines: const []),
  line: const ModifierLine(text: 'line'),
  values: values,
);

ParsedItem _item(ItemRarity rarity, {String typeLine = 'Ring'}) =>
    ParsedItem(rarity: rarity, typeLine: typeLine);

void main() {
  group(BuildTradeQuery, () {
    final build = BuildTradeQuery(_data);

    test('a rare item: base type, non-unique, a filter per modifier', () {
      final built = build(_fixture('rare_armour_es_boots_simple'));

      expect(built.isBaseTypeKnown, isTrue);
      expect(built.unmatched, isEmpty);
      expect(built.query.type, 'Cryptic Leggings');
      expect(built.query.rarity, RarityFilter.nonUnique);
      expect(built.query.corrupted, isFalse);
      expect(
        [for (final f in built.query.stats) (f.id, f.itemValue, f.min)],
        [
          ('explicit.stat_2250533757', 30, 27),
          ('explicit.stat_3372524247', 40, 36),
          ('explicit.stat_99927264', 50, 45),
          ('explicit.stat_1671376347', 33, 29),
        ],
      );
      expect(built.query.stats.any((f) => f.disabled), isFalse);
    });

    test('a unique: name and type, no enabled stat filters', () {
      final built = build(_fixture('unique_kalandra_touch_ring'));

      expect(built.query.name, "Kalandra's Touch");
      expect(built.query.type, 'Ring');
      expect(built.query.rarity, RarityFilter.unique);
      expect(built.query.stats.where((f) => !f.disabled), isEmpty);
    });

    test('a fractured modifier: searched as fractured, with the choice to '
        'search it as any explicit', () {
      final built = build(_fixture('rare_fractured_spirit_mana_sceptre'));

      final [spirit, mana, allies] = built.query.stats;
      expect(spirit.id, 'fractured.stat_3984865854');
      expect(
        spirit.origin,
        const StatOrigin(
          kind: ModifierOrigin.fractured,
          originId: 'fractured.stat_3984865854',
          anyId: 'explicit.stat_3984865854',
        ),
      );
      expect(spirit.requiresOrigin, isTrue);
      expect(mana.origin?.anyId, 'explicit.stat_1050105434');
      expect(mana.requiresOrigin, isTrue);
      expect(allies.id, 'explicit.stat_2854751904');
      expect(allies.origin, isNull);
      expect(allies.requiresOrigin, isFalse);
    });

    test('defaults to instant buyout listings', () {
      final built = build(_fixture('rare_armour_es_boots_simple'));

      expect(built.query.status, ListingStatus.securable);
    });

    test('applies the search options: roll share and listing status', () {
      final built = build(
        _fixture('rare_armour_es_boots_simple'),
        options: const SearchOptions(
          rollFraction: 1,
          listingStatus: ListingStatus.online,
        ),
      );

      expect(built.query.status, ListingStatus.online);
      expect([for (final f in built.query.stats) f.min], [30, 40, 50, 33]);
    });
  });

  group(TradeQueryBuilder, () {
    const builder = TradeQueryBuilder();
    const ring = TradeItemEntry(category: 'accessory', type: 'Ring');

    BuiltTradeQuery rare(List<MatchedStat> matched) => builder.build(
      _item(ItemRarity.rare),
      baseType: ring,
      matches: StatMatchResult(matched: matched, unmatched: const []),
    );

    test('bounds use 90% of the roll, rounded toward zero', () {
      final stats = rare([
        _match([33]),
        _match([7.5]),
      ]).query.stats;

      expect(stats.map((f) => f.min), [29, 6.7]);
    });

    test('a negative value becomes an upper bound', () {
      final filter = rare([
        _match([-73]),
      ]).query.stats.single;

      expect(filter.min, isNull);
      expect(filter.max, -65);
    });

    test('a range like "Adds 1 to 69" uses the average', () {
      final filter = rare([
        _match([1, 69]),
      ]).query.stats.single;

      expect(filter.itemValue, 35);
      expect(filter.min, 31);
    });

    test('a line without numbers has no bounds', () {
      final filter = rare([_match([])]).query.stats.single;

      expect((filter.min, filter.max, filter.itemValue), (null, null, null));
    });

    test('a desecrated stat gets an origin choice', () {
      final built = rare([
        _match([12], id: 'desecrated.stat_7'),
      ]);

      expect(
        built.query.stats.single.origin,
        const StatOrigin(
          kind: ModifierOrigin.desecrated,
          originId: 'desecrated.stat_7',
          anyId: 'explicit.stat_7',
        ),
      );
    });

    test('no origin choice when the explicit stat does not exist', () {
      final built = builder.build(
        _item(ItemRarity.rare),
        baseType: ring,
        matches: StatMatchResult(
          matched: [
            _match([12], id: 'fractured.stat_7'),
          ],
          unmatched: const [],
        ),
        statIds: const {'fractured.stat_7'},
      );

      expect(built.query.stats.single.origin, isNull);
      expect(built.query.stats.single.id, 'fractured.stat_7');
    });

    test('other stat groups get no origin choice', () {
      for (final id in ['explicit.stat_7', 'crafted.stat_7', 'rune.stat_7']) {
        expect(
          rare([
            _match([1], id: id),
          ]).query.stats.single.origin,
          isNull,
        );
      }
    });

    test('rune lines are switched off', () {
      final stats = rare([
        _match([10]),
        _match([9], kind: ModifierKind.rune),
      ]).query.stats;

      expect(stats.map((f) => f.disabled), [false, true]);
    });

    test('unique modifiers are kept but switched off; corruption copied', () {
      final built = builder.build(
        const ParsedItem(
          rarity: .unique,
          name: 'Blackflame',
          typeLine: 'Amethyst Ring',
          isCorrupted: true,
        ),
        baseType: null,
        matches: StatMatchResult(
          matched: [
            _match([20], kind: ModifierKind.unique),
          ],
          unmatched: const [],
        ),
      );

      expect(built.query.name, 'Blackflame');
      expect(built.query.type, 'Amethyst Ring');
      expect(built.query.corrupted, isTrue);
      expect(built.query.stats.single.disabled, isTrue);
      expect(built.isBaseTypeKnown, isFalse);
    });

    test('a magic item without a known base type has no type', () {
      final built = builder.build(
        _item(ItemRarity.magic, typeLine: 'Electrocuting Ruby Ring of Luck'),
        baseType: null,
        matches: const StatMatchResult(matched: [], unmatched: []),
      );

      expect(built.query.type, isNull);
      expect(built.isBaseTypeKnown, isFalse);
    });

    test('currency and other items search by type only', () {
      final built = builder.build(
        _item(ItemRarity.currency, typeLine: 'Vaal Orb'),
        baseType: null,
        matches: StatMatchResult(
          matched: [
            _match([1]),
          ],
          unmatched: const [],
        ),
      );

      expect(built.query, const TradeSearchQuery(type: 'Vaal Orb'));
    });

    test('quality, item level and sockets are switched-off minimums', () {
      final built = builder.build(
        _fixture('normal_exceptional_30pct_qual_3_socket_staff'),
        baseType: null,
        matches: const StatMatchResult(matched: [], unmatched: []),
      );

      expect(built.query.quality, const RangeFilter(min: 30, disabled: true));
      expect(built.query.itemLevel, const RangeFilter(min: 79, disabled: true));
      expect(
        built.query.runeSockets,
        const RangeFilter(min: 3, disabled: true),
      );
      // Switched off, so the Ctrl+D search does not send them.
      expect(toSearchRequestDto(built.query).query.filters.keys, [
        'type_filters',
        'misc_filters',
      ]);
    });

    test('an item without quality or sockets has no such filters', () {
      final built = rare(const []);

      expect(built.query.quality, isNull);
      expect(built.query.itemLevel, isNull);
      expect(built.query.runeSockets, isNull);
    });

    test('a custom roll fraction', () {
      final built = const TradeQueryBuilder(rollFraction: 1).build(
        _item(ItemRarity.rare),
        baseType: ring,
        matches: StatMatchResult(
          matched: [
            _match([33]),
          ],
          unmatched: const [],
        ),
      );

      expect(built.query.stats.single.min, 33);
    });
  });
}
