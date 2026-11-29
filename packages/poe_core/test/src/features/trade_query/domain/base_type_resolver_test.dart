import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

const _items = [
  TradeItemEntry(category: 'accessory', type: 'Gold Ring'),
  TradeItemEntry(category: 'accessory', type: 'Ring'),
  TradeItemEntry(category: 'weapon', type: 'Wand'),
  TradeItemEntry(category: 'weapon', type: 'Galvanic Wand'),
  TradeItemEntry(category: 'flask', type: 'Ultimate Life Flask'),
  TradeItemEntry(category: 'armour', type: 'Plate Gauntlets'),
  TradeItemEntry(
    category: 'accessory',
    type: 'Gold Ring',
    name: 'Andvarius',
    isUnique: true,
    discriminator: 'legacy',
  ),
  TradeItemEntry(
    category: 'accessory',
    type: 'Gold Ring',
    name: 'Andvarius',
    isUnique: true,
  ),
];

ParsedItem _item(ItemRarity rarity, String typeLine, {String? name}) =>
    ParsedItem(rarity: rarity, typeLine: typeLine, name: name);

void main() {
  final resolver = BaseTypeResolver(_items);

  group(BaseTypeResolver, () {
    test('finds an identified unique by name and base, current version', () {
      expect(
        resolver.resolve(_item(.unique, 'Gold Ring', name: 'Andvarius')),
        _items.last,
      );
    });

    test('finds the base of an unidentified unique', () {
      expect(resolver.resolve(_item(.unique, 'Gold Ring'))?.type, 'Gold Ring');
    });

    test('finds a rare item by its type line', () {
      expect(
        resolver
            .resolve(_item(.rare, 'Plate Gauntlets', name: 'Sol Hand'))
            ?.category,
        'armour',
      );
    });

    test('finds the longest base inside a magic name', () {
      expect(
        resolver
            .resolve(_item(.magic, 'Chalybeous Galvanic Wand of the Wizard'))
            ?.type,
        'Galvanic Wand',
      );
    });

    test('ignores a quality prefix such as Superior', () {
      expect(
        resolver.resolve(_item(.normal, 'Superior Ultimate Life Flask'))?.type,
        'Ultimate Life Flask',
      );
    });

    test('matches whole words only', () {
      expect(resolver.resolveBaseType("Ringmaster's Coat"), isNull);
    });

    test('returns null for an unknown base', () {
      expect(resolver.resolve(_item(.rare, 'Mystery Thing')), isNull);
    });
  });
}
