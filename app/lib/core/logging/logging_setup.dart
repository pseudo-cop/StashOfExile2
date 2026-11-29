import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:stashofexile2/core/logging/rotating_file_log_writer.dart';

final _log = Logger('app');

/// Sends every log record to the console and to a rotating log file, and
/// logs uncaught Flutter and platform errors.
///
/// Log files live in `%LOCALAPPDATA%\StashOfExile2Dart\logs`, apart from the
/// original Python app's `%APPDATA%\StashOfExile2` folder.
void setUpLogging() {
  Logger.root.level = kDebugMode ? Level.ALL : Level.INFO;

  final writer = _openLogFile();
  Logger.root.onRecord.listen((record) {
    final line = _format(record);
    debugPrint(line);
    try {
      writer?.write(line);
    } on FileSystemException catch (error) {
      debugPrint('Could not write to the log file: $error');
    }
  });

  FlutterError.onError = (details) {
    _log.severe('Uncaught Flutter error', details.exception, details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    _log.severe('Uncaught error', error, stack);
    return true;
  };

  if (writer != null) _log.info('Logging to ${writer.file.path}');
}

RotatingFileLogWriter? _openLogFile() {
  final localAppData = Platform.environment['LOCALAPPDATA'];
  if (localAppData == null) {
    debugPrint('LOCALAPPDATA is not set; logging to the console only.');
    return null;
  }
  final sep = Platform.pathSeparator;
  final writer = RotatingFileLogWriter(
    Directory('$localAppData${sep}StashOfExile2Dart${sep}logs'),
  );
  try {
    writer.open();
    return writer;
  } on FileSystemException catch (error) {
    debugPrint('Could not open the log file: $error');
    return null;
  }
}

String _format(LogRecord record) {
  final buffer = StringBuffer()
    ..write(record.time.toIso8601String())
    ..write(' ${record.level.name.padRight(7)}')
    ..write(' [${record.loggerName}] ')
    ..write(record.message);
  if (record.error case final error?) buffer.write(' | $error');
  if (record.stackTrace case final stack?) buffer.write('\n$stack');
  return buffer.toString();
}
