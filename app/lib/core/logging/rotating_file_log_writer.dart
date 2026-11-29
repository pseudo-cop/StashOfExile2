import 'dart:io';

/// Appends log lines to a file and rotates it when it grows too large.
///
/// `app.log` is the current file; older ones are `app.1.log` (newest) up to
/// `app.<maxBackups>.log` (oldest).
class RotatingFileLogWriter {
  /// Creates a writer that logs to `app.log` in [directory].
  new(
    this.directory, {
    this.maxBytes = 1024 * 1024,
    this.maxBackups = 3,
  }) : _file = File('${directory.path}${Platform.pathSeparator}app.log');

  /// Folder that holds the log files.
  final Directory directory;

  /// Size at which the current file is rotated.
  final int maxBytes;

  /// How many rotated files to keep.
  final int maxBackups;

  final File _file;
  int _size = 0;

  /// The current log file.
  File get file => _file;

  /// Creates the folder if needed, and rotates a file left over from the last
  /// run that is already too large.
  void open() {
    directory.createSync(recursive: true);
    _size = _file.existsSync() ? _file.lengthSync() : 0;
    if (_size >= maxBytes) _rotate();
  }

  /// Appends [line] and a newline.
  void write(String line) {
    final text = '$line\n';
    _file.writeAsStringSync(text, mode: FileMode.append, flush: true);
    _size += text.length;
    if (_size >= maxBytes) _rotate();
  }

  void _rotate() {
    String backup(int n) =>
        '${directory.path}${Platform.pathSeparator}app.$n.log';

    final oldest = File(backup(maxBackups));
    if (oldest.existsSync()) oldest.deleteSync();
    for (var n = maxBackups - 1; n >= 1; n--) {
      final older = File(backup(n));
      if (older.existsSync()) older.renameSync(backup(n + 1));
    }
    if (_file.existsSync()) _file.renameSync(backup(1));
    _size = 0;
  }
}
