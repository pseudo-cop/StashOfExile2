import 'dart:io';

/// The app's data folder, `%LOCALAPPDATA%\StashOfExile2Dart`, kept apart from
/// the original Python app's `%APPDATA%\StashOfExile2`.
///
/// Null when `LOCALAPPDATA` is not set.
Directory? appDataDirectory() {
  final localAppData = Platform.environment['LOCALAPPDATA'];
  if (localAppData == null) return null;
  return Directory('$localAppData${Platform.pathSeparator}StashOfExile2Dart');
}
