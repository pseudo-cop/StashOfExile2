// Dev tool: builds the trade search for item fixtures with the real trade
// data from the app's cache, and prints the request JSON.
//
// Run from packages/poe_core:
//   dart run tool/build_queries.dart <path to cache.db> [fixture name ...]
//
// Without fixture names it prints a summary line for every fixture. It never
// sends anything to the trade site.
import 'dart:convert';
import 'dart:io';

import 'package:poe_core/poe_core.dart';

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln(
      'Usage: dart run tool/build_queries.dart <cache.db> [fixture ...]',
    );
    exitCode = 64;
    return;
  }
  final db = CacheDatabase.open(File(args.first));
  final data = await StatDataLocalDataSource(db).read();
  await db.close();
  if (data == null) {
    stderr.writeln('No trade data in ${args.first}');
    exitCode = 1;
    return;
  }

  const parser = ItemTextParser();
  final build = BuildTradeQuery(data);
  final names = args.skip(1).toList();
  final files =
      Directory('../../test_data/items')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.txt'))
          .where(
            (f) =>
                names.isEmpty ||
                names.contains(f.uri.pathSegments.last.replaceAll('.txt', '')),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  const encoder = JsonEncoder.withIndent('  ');
  for (final file in files) {
    final name = file.uri.pathSegments.last.replaceAll('.txt', '');
    final built = build(parser.parse(file.readAsStringSync()));
    final query = built.query;
    if (names.isEmpty) {
      final enabled = query.stats.where((f) => !f.disabled).length;
      stdout.writeln(
        '${name.padRight(52)} type: ${query.type ?? '-'} | '
        '$enabled/${query.stats.length} filters on | '
        'unmatched ${built.unmatched.length}'
        '${built.isBaseTypeKnown ? '' : ' | base type unknown'}',
      );
    } else {
      stdout
        ..writeln('== $name')
        ..writeln(encoder.convert(toSearchRequestDto(query).toJson()));
    }
  }
}
