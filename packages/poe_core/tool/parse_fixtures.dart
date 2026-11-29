// Dev tool: parses every fixture and prints what was not recognised.
// Run from packages/poe_core: dart run tool/parse_fixtures.dart
import 'dart:io';

import 'package:poe_core/poe_core.dart';

void main() {
  const parser = ItemTextParser();
  final files =
      Directory('../../test_data/items')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.txt'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final counts = <String, int>{};
  for (final file in files) {
    final name = file.uri.pathSegments.last;
    try {
      final item = parser.parse(file.readAsStringSync());
      for (final line in item.unparsedLines) {
        counts.update(line, (n) => n + 1, ifAbsent: () => 1);
      }
      final unknown = item.modifiers.where(
        (m) => m.kind == ModifierKind.unknown,
      );
      if (unknown.isNotEmpty) {
        final headers = unknown.map((m) => m.header);
        stdout.writeln('$name: unknown header $headers');
      }
    } on ItemParseException catch (e) {
      stdout.writeln('$name: $e');
    }
  }
  stdout.writeln('${files.length} files; unparsed lines by count:');
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final e in sorted) {
    stdout.writeln('${e.value.toString().padLeft(3)}  ${e.key}');
  }
}
