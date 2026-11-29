// Dev tool: prices one item fixture on the live trade site, end to end
// (build query -> search -> fetch, through the rate limiter).
//
// Run from packages/poe_core:
//   dart run tool/price_fixture.dart <cache.db> <fixture name> [league]
//
// Each run makes one search and one fetch request.
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln(
      'Usage: dart run tool/price_fixture.dart <cache.db> <fixture> [league]',
    );
    exitCode = 64;
    return;
  }
  Logger.root
    ..level = Level.INFO
    ..onRecord.listen((r) => stderr.writeln('[${r.loggerName}] ${r.message}'));

  final db = CacheDatabase.open(File(args[0]));
  final data = await StatDataLocalDataSource(db).read();
  await db.close();
  if (data == null) {
    stderr.writeln('No trade data in ${args[0]}');
    exitCode = 1;
    return;
  }
  final league = args.length > 2 ? args[2] : data.leagues.first.id;
  final text = File('../../test_data/items/${args[1]}.txt').readAsStringSync();
  final built = BuildTradeQuery(data)(const ItemTextParser().parse(text));

  final search = SearchListings(
    TradeSearchRepositoryImpl(TradeSearchRemoteDataSource(createTradeDio())),
  );
  try {
    final result = await search(built.query, league: league, listingCount: 5);
    stdout.writeln('${args[1]} in $league: ${result.total} listings');
    for (final listing in result.listings) {
      final price = listing.price;
      stdout.writeln(
        '  ${price == null ? 'no price' : '${price.amount} ${price.currency}'}'
        '${listing.isSellerOnline ? ' (online)' : ''}',
      );
    }
  } on TradeRateLimitedException catch (error) {
    stderr.writeln('Rate limited: $error');
    exitCode = 2;
  } on TradeApiException catch (error) {
    stderr.writeln('Trade API error: $error');
    exitCode = 1;
  }
}
