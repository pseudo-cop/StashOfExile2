import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/item_capture/platform/recording_item_text_source.dart';

import '../../../helpers/fakes.dart';

const _crossbow =
    'Item Class: Crossbows\r\n'
    'Rarity: Rare\r\n'
    'Glyph Core\r\n'
    'Siege Crossbow\r\n'
    '--------\r\n'
    'Item Level: 84\r\n';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('soe2_fixtures_'));
  tearDown(() => dir.deleteSync(recursive: true));

  List<String> fileNames() =>
      [for (final f in dir.listSync()) f.uri.pathSegments.last]..sort();

  File fixture(String name) =>
      File('${dir.path}${Platform.pathSeparator}$name');

  group(RecordingItemTextSource, () {
    test('passes the text through and saves it unchanged', () async {
      final recorder = RecordingItemTextSource(
        FakeItemTextSource(_crossbow),
        dir,
      );

      expect(await recorder.copyItemText(), _crossbow);
      expect(fileNames(), ['new_rare_glyph_core_siege_crossbow.txt']);
      expect(
        fixture('new_rare_glyph_core_siege_crossbow.txt').readAsStringSync(),
        _crossbow,
      );
    });

    test('skips text already saved, ignoring line endings', () async {
      fixture('rare_crossbow.txt').writeAsStringSync(
        '${_crossbow.replaceAll('\r\n', '\n')}\n',
      );
      final recorder = RecordingItemTextSource(
        FakeItemTextSource(_crossbow),
        dir,
      );

      await recorder.copyItemText();

      expect(fileNames(), ['rare_crossbow.txt']);
    });

    test('adds a number when the name is taken by another item', () async {
      final source = FakeItemTextSource(_crossbow);
      final recorder = RecordingItemTextSource(source, dir);
      await recorder.copyItemText();

      source.next = () async => _crossbow.replaceAll('84', '85');
      await recorder.copyItemText();

      expect(fileNames(), [
        'new_rare_glyph_core_siege_crossbow.txt',
        'new_rare_glyph_core_siege_crossbow_2.txt',
      ]);
    });

    test('saves nothing when the capture fails', () async {
      final source = FakeItemTextSource()
        ..next = () async => throw const ItemCaptureException(
          .nothingCopied,
          'timed out',
        );
      final recorder = RecordingItemTextSource(source, dir);

      await expectLater(
        recorder.copyItemText(),
        throwsA(isA<ItemCaptureException>()),
      );
      expect(fileNames(), isEmpty);
    });
  });

  group('fixtureBaseName', () {
    test('uses rarity and every name line', () {
      expect(fixtureBaseName(_crossbow), 'new_rare_glyph_core_siege_crossbow');
    });

    test('handles single-line names and punctuation', () {
      expect(
        fixtureBaseName(
          'Item Class: Stackable Currency\nRarity: Currency\n'
          "Lesser Jeweller's Orb\n--------\n",
        ),
        'new_currency_lesser_jeweller_s_orb',
      );
    });

    test('falls back to "item" for unknown shapes', () {
      expect(fixtureBaseName('not an item'), 'new_item');
    });
  });

  group('findFixtureDirectory', () {
    test('walks up to the folder that holds test_data/items', () {
      final sep = Platform.pathSeparator;
      final items = Directory('${dir.path}${sep}test_data${sep}items')
        ..createSync(recursive: true);
      final nested = Directory('${dir.path}${sep}app${sep}build')
        ..createSync(recursive: true);

      expect(findFixtureDirectory([nested])?.path, items.absolute.path);
    });

    test('returns null when there is none', () {
      expect(findFixtureDirectory([dir]), isNull);
    });
  });
}
