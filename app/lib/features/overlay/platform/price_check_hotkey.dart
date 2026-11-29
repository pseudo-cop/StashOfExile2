import 'package:flutter/services.dart';
import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:win32/win32.dart';

/// The global price check hotkey, Ctrl+D.
///
/// Fires its callback once per physical key press: Windows repeats global
/// hotkeys while held, and those repeats are dropped by a [SinglePressGate].
class PriceCheckHotkey {
  /// Creates the hotkey. Call [register] to start listening.
  new();

  static final _log = Logger('hotkey');

  final _hotKey = HotKey(
    identifier: 'price-check',
    key: PhysicalKeyboardKey.keyD,
    modifiers: [HotKeyModifier.control],
  );

  final _gate = SinglePressGate(
    isKeyDown: () => GetAsyncKeyState(VK_D) & 0x8000 != 0,
  );

  /// Registers Ctrl+D system-wide and calls [onPressed] once per press.
  ///
  /// Logs and returns `false` when another app already owns Ctrl+D (for
  /// example the original StashOfExile2).
  Future<bool> register(void Function() onPressed) async {
    // Clears registrations left over from a hot restart.
    await hotKeyManager.unregisterAll();
    try {
      await hotKeyManager.register(
        _hotKey,
        keyDownHandler: (_) {
          if (_gate.tryPress()) {
            _log.fine('Price check hotkey pressed');
            onPressed();
          }
        },
      );
    } on PlatformException catch (error) {
      _log.severe(
        'Could not register Ctrl+D. Is another app using it, such as the '
        'original StashOfExile2?',
        error,
      );
      return false;
    }
    _log.info('Price check hotkey registered: Ctrl+D');
    return true;
  }

  /// Unregisters the hotkey.
  Future<void> dispose() async {
    _gate.dispose();
    await hotKeyManager.unregister(_hotKey);
  }
}
