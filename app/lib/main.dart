import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:stashofexile2/core/di/service_locator.dart';
import 'package:stashofexile2/core/logging/logging_setup.dart';
import 'package:stashofexile2/core/platform/app_tray.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/platform/price_check_hotkey.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_page.dart';

/// App entry point: sets up logging and services, turns the window into an
/// overlay, registers the price check hotkey, and adds the tray icon.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setUpLogging();
  configureDependencies();

  getIt<OverlayWindow>().initialize();
  final cubit = getIt<OverlayCubit>();
  await getIt<PriceCheckHotkey>().register(cubit.captureItem);
  getIt<AppTray>().show(onQuit: _quit);

  runApp(
    BlocProvider.value(value: cubit, child: const StashOfExileApp()),
  );
}

/// Releases the hotkey and the tray icon, then ends the process.
Future<void> _quit() async {
  Logger('app').info('Quit from the tray');
  getIt<AppTray>().dispose();
  await getIt<PriceCheckHotkey>().dispose();
  await getIt<OverlayCubit>().close();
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
      theme: ThemeData(
        brightness: .dark,
        colorScheme: .fromSeed(
          seedColor: const Color(0xFFB08D57),
          brightness: .dark,
        ),
      ),
      home: const Scaffold(
        backgroundColor: Colors.transparent,
        body: OverlayPage(),
      ),
    );
  }
}
