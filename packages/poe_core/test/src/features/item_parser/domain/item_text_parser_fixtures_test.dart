// Golden tests: every real item text in test_data/items has its expected
// parse in test_data/parsed/<name>.json.
//
// After an intended parser change, regenerate the goldens and review the
// diff before committing:
//
//   UPDATE_GOLDENS=true dart test test/src/features/item_parser
import 'dart:io';

import 'package:poe_core/poe_core.dart';
import 'package:test/test.dart';

import '../../../../helpers/parsed_item_json.dart';

const _fixtures = '../../test_data/items';
const _goldens = '../../test_data/parsed';

void main() {
  final update = Platform.environment['UPDATE_GOLDENS'] == 'true';
  const parser = ItemTextParser();

  final fixtures =
      Directory(_fixtures)
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.txt'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  test('finds the fixtures', () {
    expect(fixtures, isNotEmpty);
  });

  group('fixture', () {
    for (final fixture in fixtures) {
      final name = fixture.uri.pathSegments.last.replaceAll('.txt', '');

      test(name, () {
        final item = parser.parse(fixture.readAsStringSync());
        final actual = parsedItemJson(item);
        final golden = File('$_goldens/$name.json');

        if (update) {
          golden
            ..createSync(recursive: true)
            ..writeAsStringSync(actual);
          return;
        }
        expect(
          golden.existsSync(),
          isTrue,
          reason: 'No golden for $name. Run with UPDATE_GOLDENS=true.',
        );
        expect(actual, golden.readAsStringSync().replaceAll('\r\n', '\n'));
      });
    }
  });

  test('every golden has a fixture', () {
    final fixtureNames = {
      for (final f in fixtures) f.uri.pathSegments.last.replaceAll('.txt', ''),
    };
    final orphans = [
      for (final golden in Directory(_goldens).listSync().whereType<File>())
        if (!fixtureNames.contains(
          golden.uri.pathSegments.last.replaceAll('.json', ''),
        ))
          golden.path,
    ];
    expect(orphans, isEmpty, reason: 'Delete goldens of removed fixtures.');
  });

  test('no modifier header is left unparsed or unknown', () {
    for (final fixture in fixtures) {
      final item = parser.parse(fixture.readAsStringSync());
      expect(
        item.unparsedLines.where((line) => line.startsWith('{ ')),
        isEmpty,
        reason: fixture.path,
      );
      expect(
        item.modifiers.where((m) => m.kind == ModifierKind.unknown),
        isEmpty,
        reason: fixture.path,
      );
    }
  });
}
