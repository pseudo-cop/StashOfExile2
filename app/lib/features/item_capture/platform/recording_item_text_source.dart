import 'dart:io';

import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';

/// Debug tool: saves every captured item text as a parser fixture.
///
/// Wraps another [ItemTextSource] and writes what it returns, unchanged, to
/// [directory] (normally `test_data/items`). It records the text the capture
/// already read, so the clipboard is still read once per key press.
///
/// Files are named `new_<rarity>_<item name>.txt`, so they sort together and
/// are easy to spot for review and renaming. A capture whose text matches an
/// existing fixture is not saved again.
class RecordingItemTextSource implements ItemTextSource {
  /// Creates a recorder that saves the captures of the wrapped source into
  /// [directory].
  new(this._inner, this.directory);

  final ItemTextSource _inner;

  /// Folder the fixtures are written to.
  final Directory directory;

  static final _log = Logger('fixture_recorder');

  @override
  Future<String> copyItemText() async {
    final text = await _inner.copyItemText();
    _record(text);
    return text;
  }

  void _record(String text) {
    if (text.trim().isEmpty) return;
    try {
      final existing = _findSameText(text);
      if (existing != null) {
        _log.info('Already a fixture: ${_name(existing)}');
        return;
      }
      final file = _freeFile(fixtureBaseName(text))
        ..writeAsStringSync(text, flush: true);
      _log.info('Saved fixture: ${file.path}');
    } on FileSystemException catch (error) {
      _log.warning('Could not save the capture as a fixture', error);
    }
  }

  /// Returns the fixture whose text matches [text], ignoring line endings and
  /// surrounding whitespace (git checks fixtures out with LF endings, while
  /// the game copies with CRLF).
  File? _findSameText(String text) {
    final wanted = _normalize(text);
    for (final entity in directory.listSync()) {
      if (entity is File &&
          entity.path.endsWith('.txt') &&
          _normalize(entity.readAsStringSync()) == wanted) {
        return entity;
      }
    }
    return null;
  }

  File _freeFile(String baseName) {
    final sep = Platform.pathSeparator;
    var file = File('${directory.path}$sep$baseName.txt');
    for (var n = 2; file.existsSync(); n++) {
      file = File('${directory.path}$sep${baseName}_$n.txt');
    }
    return file;
  }

  static String _normalize(String text) =>
      text.replaceAll('\r\n', '\n').trim();

  static String _name(File file) => file.uri.pathSegments.last;
}

/// File name, without extension, for a fixture of [itemText]:
/// `new_<rarity>_<item name>`, for example
/// `new_rare_glyph_core_siege_crossbow`.
///
/// The name is read from the lines between `Rarity:` and the first
/// separator. Unknown shapes fall back to `item`.
String fixtureBaseName(String itemText) {
  final lines = itemText.replaceAll('\r\n', '\n').split('\n');
  final rarityIndex = lines.indexWhere((line) => line.startsWith('Rarity: '));

  var rarity = 'item';
  final nameLines = <String>[];
  if (rarityIndex >= 0) {
    rarity = _slug(lines[rarityIndex].substring('Rarity: '.length));
    for (final line in lines.skip(rarityIndex + 1)) {
      if (line.startsWith('--------')) break;
      nameLines.add(line);
    }
  }
  final name = _slug(nameLines.join(' '));
  final parts = [
    'new',
    if (rarity.isNotEmpty) rarity else 'item',
    if (name.isNotEmpty) name,
  ];
  return parts.join('_');
}

String _slug(String text) {
  final slug = text
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return slug.length <= 60 ? slug : slug.substring(0, 60);
}

/// Finds the repository's `test_data/items` folder by walking up from each
/// of [startDirectories]. `flutter run` starts in `app/`, and the built exe
/// lives under `app/build/`, so both lead to the repository root.
Directory? findFixtureDirectory(Iterable<Directory> startDirectories) {
  final sep = Platform.pathSeparator;
  for (final start in startDirectories) {
    var dir = start.absolute;
    while (true) {
      final candidate = Directory('${dir.path}${sep}test_data${sep}items');
      if (candidate.existsSync()) return candidate;
      final parent = dir.parent;
      if (parent.path == dir.path) break;
      dir = parent;
    }
  }
  return null;
}
