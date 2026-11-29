import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/config/app_info.dart';
import 'package:stashofexile2/core/config/trade_config.dart';
import 'package:stashofexile2/core/platform/app_paths.dart';
import 'package:stashofexile2/core/platform/app_tray.dart';
import 'package:stashofexile2/core/platform/link_opener.dart';
import 'package:stashofexile2/features/app_update/platform/update_installer.dart';
import 'package:stashofexile2/features/app_update/presentation/update_cubit.dart';
import 'package:stashofexile2/features/item_capture/platform/recording_item_text_source.dart';
import 'package:stashofexile2/features/item_capture/platform/win32_item_text_source.dart';
import 'package:stashofexile2/features/overlay/platform/native_overlay_window.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_hotkeys.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/price_check_preferences.dart';
import 'package:stashofexile2/features/settings/presentation/settings_cubit.dart';
import 'package:stashofexile2/features/settings/presentation/settings_state.dart';

/// The app's service locator. Only the composition root (this file and
/// `main.dart`) reads from it; everything else gets its dependencies through
/// constructors.
final GetIt getIt = GetIt.instance;

/// Whether to save each capture into `test_data/items` as a parser fixture.
///
/// Off unless the app runs with `--dart-define=SAVE_CAPTURES=true`, and
/// always off in profile and release builds.
const bool _saveCaptures = kDebugMode && bool.fromEnvironment('SAVE_CAPTURES');

final _log = Logger('app');

/// Registers every service, use case and cubit. [quitApp] closes the app;
/// the update cubit runs it once the installer has started.
void configureDependencies({required Future<void> Function() quitApp}) {
  getIt
    // Platform services.
    ..registerLazySingleton<ItemTextSource>(_itemTextSource)
    ..registerLazySingleton<OverlayWindow>(NativeOverlayWindow.new)
    ..registerLazySingleton(OverlayHotkeys.new)
    ..registerLazySingleton(AppTray.new)
    ..registerLazySingleton<LinkOpener>(ShellLinkOpener.new)
    ..registerLazySingleton<UpdateInstaller>(InnoUpdateInstaller.new)
    // Data.
    ..registerLazySingleton(_openCacheDatabase, dispose: (db) => db.close())
    ..registerLazySingleton(() => createTradeDio(userAgent: tradeUserAgent))
    ..registerLazySingleton<StatDataRepository>(
      () => StatDataRepositoryImpl(
        remote: StatDataRemoteDataSource(getIt()),
        local: StatDataLocalDataSource(getIt()),
      ),
    )
    ..registerLazySingleton<TradeSearchRepository>(
      () => TradeSearchRepositoryImpl(TradeSearchRemoteDataSource(getIt())),
    )
    ..registerLazySingleton<UpdateRepository>(
      () => UpdateRepositoryImpl(
        GitHubReleaseRemoteDataSource(
          createGitHubDio(userAgent: tradeUserAgent),
          repository: releaseRepository,
        ),
      ),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(SettingsLocalDataSource(getIt())),
    )
    // Use cases.
    ..registerFactory(() => CaptureItemText(getIt()))
    ..registerFactory(() => LoadStatData(getIt()))
    ..registerFactory(() => SearchListings(getIt()))
    ..registerFactory(() => CheckForUpdate(getIt(), currentVersion: appVersion))
    ..registerFactory(() => DownloadUpdate(getIt()))
    ..registerFactory(() => LoadSettings(getIt()))
    ..registerFactory(() => SaveSettings(getIt()))
    // Keeps the trade data and stat matcher in memory: one per app.
    ..registerLazySingleton(() => PreparePriceCheck(loadStatData: getIt()))
    // Cubits.
    ..registerLazySingleton(
      () => UpdateCubit(
        checkForUpdate: getIt(),
        downloadUpdate: getIt(),
        installer: getIt(),
        links: getIt(),
        quitApp: quitApp,
      ),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton(
      () => SettingsCubit(
        loadSettings: getIt(),
        saveSettings: getIt(),
        loadStatData: getIt(),
        defaultLeague: defaultTradeLeague,
      ),
      dispose: (cubit) => cubit.close(),
    )
    ..registerLazySingleton(
      () => OverlayCubit(
        captureItemText: getIt(),
        preparePriceCheck: getIt(),
        searchListings: getIt(),
        window: getIt(),
        preferences: () => priceCheckPreferences(getIt<SettingsCubit>().state),
        linkOpener: getIt(),
      ),
    );
}

/// What the settings in [state] decide for a price check.
PriceCheckPreferences priceCheckPreferences(SettingsState state) =>
    PriceCheckPreferences(
      league: state.league,
      searchOptions: state.settings.searchOptions,
      autoHide: Duration(seconds: state.settings.autoHideSeconds),
    );

/// Opens `cache.db` in the app data folder, or an in-memory database when
/// there is no such folder (the cache is then rebuilt on every start).
CacheDatabase _openCacheDatabase() {
  final dir = appDataDirectory();
  if (dir == null) {
    _log.warning('LOCALAPPDATA is not set; the trade data cache is in memory');
    return CacheDatabase.inMemory();
  }
  dir.createSync(recursive: true);
  final file = File('${dir.path}${Platform.pathSeparator}cache.db');
  _log.info('Cache database: ${file.path}');
  return CacheDatabase.open(file);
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
