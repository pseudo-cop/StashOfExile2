import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashofexile2/core/logging/rotating_file_log_writer.dart';

void main() {
  group(RotatingFileLogWriter, () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('soe2_logs_'));
    tearDown(() => dir.deleteSync(recursive: true));

    File logFile(String name) =>
        File('${dir.path}${Platform.pathSeparator}$name');

    test('appends lines to app.log', () {
      RotatingFileLogWriter(dir)
        ..open()
        ..write('first')
        ..write('second');

      expect(logFile('app.log').readAsStringSync(), 'first\nsecond\n');
    });

    test('rotates when the file reaches maxBytes', () {
      RotatingFileLogWriter(dir, maxBytes: 10)
        ..open()
        ..write('0123456789')
        ..write('next');

      expect(logFile('app.1.log').readAsStringSync(), '0123456789\n');
      expect(logFile('app.log').readAsStringSync(), 'next\n');
    });

    test('keeps at most maxBackups rotated files', () {
      final writer = RotatingFileLogWriter(dir, maxBytes: 1, maxBackups: 2)
        ..open();
      ['a', 'b', 'c', 'd'].forEach(writer.write);

      expect(logFile('app.1.log').readAsStringSync(), 'd\n');
      expect(logFile('app.2.log').readAsStringSync(), 'c\n');
      expect(logFile('app.3.log').existsSync(), isFalse);
    });

    test('rotates an oversized file left over from the last run', () {
      logFile('app.log').writeAsStringSync('old run, too large');

      RotatingFileLogWriter(dir, maxBytes: 5).open();

      expect(logFile('app.1.log').readAsStringSync(), 'old run, too large');
      expect(logFile('app.log').existsSync(), isFalse);
    });
  });
}
