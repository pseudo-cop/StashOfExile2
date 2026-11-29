import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stashofexile2/core/config/app_info.dart';

void main() {
  test('appVersion matches the version in pubspec.yaml', () {
    // `flutter test` runs in the app folder.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)',
      multiLine: true,
    ).firstMatch(pubspec)?.group(1);

    expect(version, appVersion);
  });

  test('the trade User-Agent carries the version', () {
    expect(tradeUserAgent, 'StashOfExile2-Dart/$appVersion');
  });
}
