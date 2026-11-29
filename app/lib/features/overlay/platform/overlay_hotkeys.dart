import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:win32/win32.dart';

/// The overlay's global hotkeys: Ctrl+D prices the hovered item, Ctrl+Alt+D
/// opens it in the editable search form.
///
/// Each fires its callback once per physical key press: Windows repeats
/// global hotkeys while held, and those repeats are dropped by a
/// [SinglePressGate].
class OverlayHotkeys {
  /// Creates the hotkeys. Call [register] to start listening.
  new();

  static final _log = Logger('hotkey');

  final _priceCheck = _GatedHotKey(
    name: 'Ctrl+D',
    hotKey: HotKey(
      identifier: 'price-check',
      key: PhysicalKeyboardKey.keyD,
      modifiers: [HotKeyModifier.control],
    ),
  );

  final _searchForm = _GatedHotKey(
    name: 'Ctrl+Alt+D',
    hotKey: HotKey(
      identifier: 'search-form',
      key: PhysicalKeyboardKey.keyD,
      modifiers: [HotKeyModifier.control, HotKeyModifier.alt],
    ),
  );

  /// Registers Ctrl+D ([onPriceCheck]) and Ctrl+Alt+D ([onSearchForm])
  /// system-wide; each callback runs once per press.
  ///
  /// Returns `false` when another app already owns one of them (for example
  /// the original StashOfExile2); the other one still works.
  Future<bool> register({
    required void Function() onPriceCheck,
    required void Function() onSearchForm,
  }) async {
    // Clears registrations left over from a hot restart.
    await hotKeyManager.unregisterAll();
    final priceCheck = await _priceCheck.register(onPriceCheck);
    final searchForm = await _searchForm.register(onSearchForm);
    return priceCheck && searchForm;
  }

  /// Unregisters the hotkeys.
  Future<void> dispose() async {
    await _priceCheck.dispose();
    await _searchForm.dispose();
  }
}

/// One hotkey and the gate that keeps it to one call per press.
class _GatedHotKey {
  new({required this.name, required this.hotKey});

  final String name;
  final HotKey hotKey;

  final _gate = SinglePressGate(
    isKeyDown: () => GetAsyncKeyState(VK_D) & 0x8000 != 0,
  );

  Future<bool> register(void Function() onPressed) async {
    try {
      await hotKeyManager.register(
        hotKey,
        keyDownHandler: (_) {
          if (_gate.tryPress()) {
            OverlayHotkeys._log.fine('Hotkey pressed: $name');
            onPressed();
          }
        },
      );
    } on PlatformException catch (error) {
      OverlayHotkeys._log.severe(
        'Could not register $name. Is another app using it, such as the '
        'original StashOfExile2?',
        error,
      );
      return false;
    }
    OverlayHotkeys._log.info('Hotkey registered: $name');
    return true;
  }

  Future<void> dispose() async {
    _gate.dispose();
    await hotKeyManager.unregister(hotKey);
  }
}
