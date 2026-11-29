import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/platform/app_tray.dart';
import 'package:stashofexile2/features/item_capture/platform/recording_item_text_source.dart';
import 'package:stashofexile2/features/item_capture/platform/win32_item_text_source.dart';
import 'package:stashofexile2/features/overlay/platform/native_overlay_window.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/platform/price_check_hotkey.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';

/// The app's service locator. Only the composition root (this file and
/// `main.dart`) reads from it; everything else gets its dependencies through
/// constructors.
final GetIt getIt = GetIt.instance;

/// Whether to save each capture into `test_data/items` as a parser fixture.
///
/// Off unless the app runs with `--dart-define=SAVE_CAPTURES=true`, and
/// always off in profile and release builds.
const bool _saveCaptures =
    kDebugMode && bool.fromEnvironment('SAVE_CAPTURES');

final _log = Logger('app');

/// Registers every service, use case and cubit.
void configureDependencies() {
  getIt
    // Platform services.
    ..registerLazySingleton<ItemTextSource>(_itemTextSource)
    ..registerLazySingleton<OverlayWindow>(NativeOverlayWindow.new)
    ..registerLazySingleton(PriceCheckHotkey.new)
    ..registerLazySingleton(AppTray.new)
    // Use cases.
    ..registerFactory(() => CaptureItemText(getIt()))
    // Cubits.
    ..registerLazySingleton(
      () => OverlayCubit(captureItemText: getIt(), window: getIt()),
    );
}

ItemTextSource _itemTextSource() {
  final source = Win32ItemTextSource();
  if (!_saveCaptures) return source;

  final fixtures = findFixtureDirectory([
    Directory.current,
    File(Platform.resolvedExecutable).parent,
  ]);
  if (fixtures == null) {
    _log.warning('SAVE_CAPTURES is on, but test_data/items was not found');
    return source;
  }
  _log.info('Saving captures as fixtures in ${fixtures.path}');
  return RecordingItemTextSource(source, fixtures);
}
