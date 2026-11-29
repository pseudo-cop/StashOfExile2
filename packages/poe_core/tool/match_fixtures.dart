// Dev tool: matches every fixture's modifier lines to trade stats and prints
// the coverage and every unmatched line.
//
// Run from packages/poe_core with a COPY of the app's trade data cache (the
// tool opens it read-write, as drift does):
//
//   Copy-Item "$env:LOCALAPPDATA\StashOfExile2Dart\cache.db" $env:TEMP\cache.db
//   dart run tool/match_fixtures.dart $env:TEMP\cache.db
import 'dart:io';

import 'package:poe_core/poe_core.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/match_fixtures.dart <cache.db copy>');
    exitCode = 64;
    return;
  }
  final db = CacheDatabase.open(File(args.single));
  final data = await StatDataLocalDataSource(db).read();
  await db.close();
  if (data == null) {
    stderr.writeln('No trade data in ${args.single}');
    exitCode = 1;
    return;
  }

  const parser = ItemTextParser();
  final matcher = StatMatcher(data.stats);
  final resolver = BaseTypeResolver(data.items);
  final files =
      Directory('../../test_data/items')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.txt'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  var matched = 0;
  var unmatched = 0;
  var unresolved = 0;
  final byKind = <ModifierKind, (int, int)>{};
  final misses = <String>[];
  for (final file in files) {
    final name = file.uri.pathSegments.last;
    final item = parser.parse(file.readAsStringSync());
    final base = resolver.resolve(item);
    if (base == null) unresolved++;
    final result = matcher.match(item, baseType: base);
    matched += result.matched.length;
    unmatched += result.unmatched.length;
    for (final m in result.matched) {
      final (ok, miss) = byKind[m.modifier.kind] ?? (0, 0);
      byKind[m.modifier.kind] = (ok + 1, miss);
    }
    for (final u in result.unmatched) {
      final (ok, miss) = byKind[u.modifier.kind] ?? (0, 0);
      byKind[u.modifier.kind] = (ok, miss + 1);
      misses.add('$name [${u.modifier.kind.name}] ${u.line.text}');
    }
  }

  final total = matched + unmatched;
  final percent = total == 0 ? 0 : (100 * matched / total).toStringAsFixed(1);
  stdout
    ..writeln('${files.length} fixtures, ${data.stats.length} trade stats')
    ..writeln('Matched $matched of $total modifier lines ($percent%)')
    ..writeln('Base type not resolved: $unresolved fixtures');
  for (final MapEntry(:key, value: (ok, miss)) in byKind.entries) {
    stdout.writeln('  ${key.name.padRight(12)} $ok matched, $miss unmatched');
  }
  stdout.writeln('Unmatched lines:');
  misses.forEach(stdout.writeln);
}
