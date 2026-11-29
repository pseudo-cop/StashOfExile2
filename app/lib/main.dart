import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/core/di/service_locator.dart';
import 'package:stashofexile2/core/logging/logging_setup.dart';
import 'package:stashofexile2/core/platform/app_tray.dart';
import 'package:stashofexile2/core/theme/app_theme.dart';
import 'package:stashofexile2/features/app_update/presentation/update_cubit.dart';
import 'package:stashofexile2/features/app_update/presentation/update_state.dart';
import 'package:stashofexile2/features/app_update/presentation/update_status_view.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_hotkeys.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_page.dart';
import 'package:stashofexile2/features/settings/presentation/settings_cubit.dart';
import 'package:stashofexile2/features/settings/presentation/settings_view.dart';

/// App entry point: sets up logging and services, loads the settings, turns
/// the window into an overlay, registers the hotkeys, and adds the tray
/// icon.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setUpLogging();
  configureDependencies(quitApp: _quit);

  final settings = getIt<SettingsCubit>();
  await settings.load();

  getIt<OverlayWindow>().initialize();
  final cubit = getIt<OverlayCubit>();
  await getIt<OverlayHotkeys>().register(
    onPriceCheck: cubit.captureItem,
    onSearchForm: cubit.openSearchForm,
  );
  getIt<AppTray>().show(
    onSettings: () {
      cubit.openSettings();
      unawaited(settings.loadLeagues());
    },
    onQuit: _quit,
  );

  final updates = getIt<UpdateCubit>();
  updates.stream.listen((state) {
    if (state is UpdateAvailable) {
      getIt<AppTray>().showUpdateAvailable(
        state.release.version.toString(),
        onClick: () {
          cubit.openSettings();
          unawaited(settings.loadLeagues());
        },
      );
    }
  });

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: cubit),
        BlocProvider.value(value: settings),
        BlocProvider.value(value: updates),
      ],
      child: const StashOfExileApp(),
    ),
  );

  unawaited(_warmStatData().then((_) => settings.loadLeagues()));
  if (settings.state.settings.checkForUpdates) unawaited(updates.check());
}

final _log = Logger('app');

/// Loads the trade reference data in the background, downloading it when the
/// cache is stale, so it is ready before the first price check.
Future<void> _warmStatData() async {
  try {
    final data = await getIt<LoadStatData>()();
    _log.info(
      'Trade data ready: ${data.stats.length} stats, '
      '${data.items.length} items, '
      'leagues ${data.leagues.map((l) => l.id).join(', ')} '
      '(downloaded ${data.fetchedAt.toLocal()})',
    );
  } on StatDataUnavailableException catch (error) {
    _log.warning('Trade data unavailable', error);
  }
}

/// Releases the hotkey, the tray icon and the database, then ends the
/// process.
Future<void> _quit() async {
  _log.info('Quit from the tray');
  getIt<AppTray>().dispose();
  await getIt<OverlayHotkeys>().dispose();
  await getIt<OverlayCubit>().close();
  await getIt.reset();
  exit(0);
}

/// Root widget of the overlay app.
class StashOfExileApp extends StatelessWidget {
  /// Creates the root widget.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stash of Exile 2',
      debugShowCheckedModeBanner: false,
      color: Colors.transparent,
      theme: buildAppTheme(),
      home: const Scaffold(
        backgroundColor: Colors.transparent,
        body: OverlayPage(
          settingsBody: SettingsView(updateStatus: UpdateStatusView()),
          settingsFooter: SettingsFooter(),
        ),
      ),
    );
  }
}
