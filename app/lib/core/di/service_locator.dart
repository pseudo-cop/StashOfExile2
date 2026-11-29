import 'package:get_it/get_it.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/item_capture/platform/win32_item_text_source.dart';
import 'package:stashofexile2/features/overlay/platform/native_overlay_window.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/platform/price_check_hotkey.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_cubit.dart';

/// The app's service locator. Only the composition root (this file and
/// `main.dart`) reads from it; everything else gets its dependencies through
/// constructors.
final GetIt getIt = GetIt.instance;

/// Registers every service, use case and cubit.
void configureDependencies() {
  getIt
    // Platform services.
    ..registerLazySingleton<ItemTextSource>(Win32ItemTextSource.new)
    ..registerLazySingleton<OverlayWindow>(NativeOverlayWindow.new)
    ..registerLazySingleton(PriceCheckHotkey.new)
    // Use cases.
    ..registerFactory(() => CaptureItemText(getIt()))
    // Cubits.
    ..registerLazySingleton(
      () => OverlayCubit(captureItemText: getIt(), window: getIt()),
    );
}
