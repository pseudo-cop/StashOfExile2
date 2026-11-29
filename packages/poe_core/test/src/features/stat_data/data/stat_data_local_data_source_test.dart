import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

StatData _data({required DateTime fetchedAt, String statText = '# to Life'}) =>
    StatData(
      fetchedAt: fetchedAt,
      stats: [
        TradeStat(id: 'explicit.a', text: statText, category: 'explicit'),
      ],
      items: const [
        TradeItemEntry(category: 'accessory', type: 'Gold Ring'),
        TradeItemEntry(
          category: 'accessory',
          type: 'Gold Ring',
          name: 'Andvarius',
          isUnique: true,
          discriminator: 'legacy',
        ),
      ],
      leagues: const [TradeLeague(id: 'Standard', text: 'Standard')],
    );

void main() {
  group(StatDataLocalDataSource, () {
    late CacheDatabase db;
    late StatDataLocalDataSource local;

    setUp(() {
      db = CacheDatabase.inMemory();
      local = StatDataLocalDataSource(db);
    });

    tearDown(() => db.close());

    test('returns null before anything is cached', () async {
      expect(await local.read(), isNull);
    });

    test('reads back what was written', () async {
      final data = _data(fetchedAt: DateTime.utc(2026, 11, 29, 12));

      await local.write(data);

      expect(await local.read(), data);
    });

    test('a write replaces the previous data', () async {
      await local.write(_data(fetchedAt: DateTime.utc(2026, 11, 28)));
      final newer = _data(
        fetchedAt: DateTime.utc(2026, 11, 29),
        statText: '# to maximum Life',
      );

      await local.write(newer);

      expect(await local.read(), newer);
    });
  });
}
