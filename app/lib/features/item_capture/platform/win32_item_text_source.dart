import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:win32/win32.dart';

/// Captures the hovered item by sending the game's own advanced copy shortcut
/// (Ctrl+Alt+C) once, then reading the clipboard once.
///
/// The advanced copy adds each modifier's kind, tier, tags and roll range,
/// which the parser relies on.
///
/// Nothing watches the clipboard: the sequence number polled while waiting is
/// a counter Windows bumps on every change, not the clipboard's contents.
class Win32ItemTextSource implements ItemTextSource {
  /// Creates the source. [copyTimeout] is how long to wait for the game to
  /// update the clipboard.
  new({
    this.copyTimeout = const Duration(milliseconds: 500),
    this.pollInterval = const Duration(milliseconds: 10),
    this.settleDelay = const Duration(milliseconds: 20),
  });

  /// How long to wait for the clipboard to change after the copy.
  final Duration copyTimeout;

  /// How often to check whether the clipboard changed.
  final Duration pollInterval;

  /// Pause after the change, so the game has closed the clipboard before it
  /// is read.
  final Duration settleDelay;

  static final _log = Logger('item_capture');

  @override
  Future<String> copyItemText() async {
    final before = GetClipboardSequenceNumber();
    _sendCopyShortcut();

    final waited = Stopwatch()..start();
    while (GetClipboardSequenceNumber() == before) {
      if (waited.elapsed >= copyTimeout) {
        throw ItemCaptureException(
          .nothingCopied,
          'Clipboard unchanged ${copyTimeout.inMilliseconds} ms after '
          'Ctrl+Alt+C.',
        );
      }
      await Future<void>.delayed(pollInterval);
    }
    _log.fine('Clipboard changed after ${waited.elapsedMilliseconds} ms');
    await Future<void>.delayed(settleDelay);

    final ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } on PlatformException catch (error) {
      throw ItemCaptureException(
        .clipboardUnavailable,
        'Clipboard read failed: ${error.message}',
      );
    }
    final text = data?.text;
    if (text == null) {
      throw const ItemCaptureException(
        .noText,
        'The clipboard changed but holds no text.',
      );
    }
    return text;
  }

  /// Sends Ctrl+Alt+C to the focused window.
  ///
  /// The hotkey's own Ctrl is usually still held. A modifier that is already
  /// down is left alone, so the user's physical key stays down as far as
  /// Windows is concerned; any other modifier is pressed before C and
  /// released after it.
  void _sendCopyShortcut() {
    bool isDown(VIRTUAL_KEY key) => GetAsyncKeyState(key) & 0x8000 != 0;
    final modifiers = [
      for (final key in [VK_CONTROL, VK_MENU])
        if (!isDown(key)) key,
    ];
    final keys = <(VIRTUAL_KEY, bool)>[
      for (final key in modifiers) (key, false),
      (VK_C, false),
      (VK_C, true),
      for (final key in modifiers.reversed) (key, true),
    ];

    using((arena) {
      final inputs = arena<INPUT>(keys.length);
      for (final (index, (key, isUp)) in keys.indexed) {
        inputs[index]
          ..type = INPUT_KEYBOARD
          ..Anonymous.ki.wVk = key
          ..Anonymous.ki.dwFlags = isUp ? KEYEVENTF_KEYUP : const .new(0);
      }
      final sent = SendInput(keys.length, inputs, sizeOf<INPUT>());
      if (sent.value != keys.length) {
        _log.warning(
          'SendInput sent ${sent.value} of ${keys.length} key events '
          '(error ${sent.error})',
        );
      }
    });
  }
}
