import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

TradeListing _listing(double? amount, [String currency = 'chaos']) =>
    TradeListing(
      id: '$amount$currency',
      price: amount == null
          ? null
          : ListingPrice(amount: amount, currency: currency),
    );

class _CountingRepository implements StatDataRepository {
  new(this.fetchedAt);

  DateTime fetchedAt;
  int loads = 0;

  @override
  Future<StatData> load({bool forceRefresh = false}) async {
    loads++;
    return StatData(
      stats: const [
        TradeStat(
          id: 'explicit.stat_3299347043',
          text: '# to maximum Life',
          category: 'explicit',
        ),
      ],
      items: const [TradeItemEntry(category: 'accessory', type: 'Gold Ring')],
      leagues: const [],
      fetchedAt: fetchedAt,
    );
  }
}

const _ring = '''
Item Class: Rings
Rarity: Rare
Storm Loop
Gold Ring
--------
Item Level: 80
--------
{ Prefix Modifier "Stout" (Tier: 4) — Life }
+68(60-69) to maximum Life
''';

void main() {
  group('summarizePrices', () {
    test('groups equal neighbouring prices, cheapest first', () {
      final groups = summarizePrices([
        _listing(2),
        _listing(2),
        _listing(10),
        _listing(1, 'divine'),
        _listing(1, 'divine'),
      ]);

      expect(groups, const [
        PriceGroup(amount: 2, currency: 'chaos', count: 2),
        PriceGroup(amount: 10, currency: 'chaos', count: 1),
        PriceGroup(amount: 1, currency: 'divine', count: 2),
      ]);
    });

    test('leaves out listings without a price', () {
      expect(summarizePrices([_listing(null), _listing(3)]), const [
        PriceGroup(amount: 3, currency: 'chaos', count: 1),
      ]);
    });

    test('is empty for no listings', () {
      expect(summarizePrices(const []), isEmpty);
    });
  });

  group(PreparePriceCheck, () {
    late DateTime now;
    late _CountingRepository repository;
    late PreparePriceCheck prepare;

    setUp(() {
      now = DateTime.utc(2026, 11, 29, 12);
      repository = _CountingRepository(now);
      prepare = PreparePriceCheck(
        loadStatData: LoadStatData(repository),
        now: () => now,
      );
    });

    test('parses the item and builds its search', () async {
      final prepared = await prepare(_ring);

      expect(prepared.item.name, 'Storm Loop');
      expect(prepared.built.query.type, 'Gold Ring');
      expect(prepared.built.query.stats.single.id, 'explicit.stat_3299347043');
      expect(prepared.built.query.stats.single.min, 61);
    });

    test('builds the search with the given options', () async {
      final prepared = await prepare(
        _ring,
        options: const SearchOptions(
          rollFraction: 0.5,
          listingStatus: ListingStatus.any,
        ),
      );

      expect(prepared.built.query.stats.single.min, 34);
      expect(prepared.built.query.status, ListingStatus.any);
    });

    test('loads the trade data once and reuses it', () async {
      await prepare(_ring);
      await prepare(_ring);

      expect(repository.loads, 1);
    });

    test('loads the trade data again once it is older than a day', () async {
      await prepare(_ring);
      now = now.add(const Duration(hours: 25));
      repository.fetchedAt = now;

      await prepare(_ring);

      expect(repository.loads, 2);
    });

    test('text that is not an item throws before loading data', () async {
      await expectLater(
        prepare('just some text'),
        throwsA(isA<ItemParseException>()),
      );
      expect(repository.loads, 0);
    });
  });
}
