import 'dart:ffi' hide Size;
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:win32/win32.dart';
import 'package:window_manager/window_manager.dart';

/// [OverlayWindow] on top of `window_manager` (window options) and `win32`
/// (positioning in physical pixels, and checking the extended styles).
class NativeOverlayWindow implements OverlayWindow {
  /// Creates the overlay window controller. [size] is in logical pixels.
  new({this.size = const Size(440, 560)});

  /// Size of the overlay window, in logical pixels.
  final Size size;

  /// Gap between the cursor and the overlay, in physical pixels.
  static const _cursorGap = 16;

  static final _log = Logger('overlay');

  late final Window _window;
  late final HWND _hwnd;

  /// Whether [takeFocus] made the window focusable.
  bool _hasTakenFocus = false;

  /// While moving: the cursor and the window's top-left corner when the
  /// move began, in physical pixels.
  ({int cursorX, int cursorY, int left, int top})? _moveStart;

  /// Window class of the top-level window that the Flutter runner creates
  /// (`app/windows/runner/win32_window.cpp`).
  static const _runnerWindowClass = 'FLUTTER_RUNNER_WIN32_WINDOW';

  @override
  void initialize() {
    // Not WindowManager.getCurrent(): it returns the *active* window, and the
    // overlay starts hidden and never activates, so it is usually null.
    final hwnd = _findOwnWindow();
    final window = hwnd == null
        ? null
        : Window.createWithNativeWindow(Pointer.fromAddress(hwnd.address));
    if (hwnd == null || window == null) {
      throw StateError(
        'No native window: no $_runnerWindowClass window in this process.',
      );
    }
    _hwnd = hwnd;
    _window = window
      ..setFrameless(true)
      ..isResizable = false
      ..isVisibleInTaskbar = false
      ..isAlwaysOnTop = true
      ..isFocusable = false
      ..isNonActivating = true
      ..backgroundColor = Colors.transparent.toNative()
      ..setSize(size.toNative(), false);
    setClickable(clickable: false);
    _checkExtendedStyles();
  }

  /// Finds this process's runner window, visible or not, active or not.
  static HWND? _findOwnWindow() {
    final ownProcess = GetCurrentProcessId();
    return using((arena) {
      final className = _runnerWindowClass.toPcwstr(allocator: arena);
      final processId = arena<Uint32>();
      HWND? after;
      while (true) {
        final found = FindWindowEx(null, after, className, null).value;
        if (found.address == 0) return null;
        GetWindowThreadProcessId(found, processId);
        if (processId.value == ownProcess) return found;
        after = found;
      }
    });
  }

  @override
  void showNearCursor() {
    final (x, y) = _positionNearCursor();
    final moved = SetWindowPos(
      _hwnd,
      HWND_TOPMOST,
      x,
      y,
      0,
      0,
      SWP_NOSIZE | SWP_NOACTIVATE,
    );
    if (!moved.value) _log.warning('SetWindowPos failed: ${moved.error}');
    _window.showInactive();
  }

  @override
  void takeFocus() {
    _log.fine('Overlay takes keyboard focus');
    _hasTakenFocus = true;
    // nativeapi drops WS_EX_NOACTIVATE once neither flag is set. focus()
    // remembers the foreground window (the game) for blur(), and works
    // around the foreground lock if needed.
    _window
      ..isNonActivating = false
      ..isFocusable = true
      ..focus();
    if (!_window.isFocused) _log.warning('The overlay did not get focus');
  }

  @override
  void releaseFocus() {
    if (!_hasTakenFocus) return;
    _hasTakenFocus = false;
    _log.fine('Overlay gives keyboard focus back');
    // blur() hands the foreground back to the window remembered by focus(),
    // so it must run while the overlay is still in front.
    _window
      ..blur()
      ..isFocusable = false
      ..isNonActivating = true;
  }

  @override
  void hide() {
    releaseFocus();
    _window.hide();
    setClickable(clickable: false);
  }

  @override
  Offset? cursorInWindow() => using((arena) {
    final point = arena<POINT>();
    if (!GetCursorPos(point).value || !ScreenToClient(_hwnd, point)) {
      return null;
    }
    final scale = GetDpiForWindow(_hwnd) / 96;
    if (scale <= 0) return null;
    return Offset(point.ref.x / scale, point.ref.y / scale);
  });

  @override
  void beginMove() => using((arena) {
    final cursor = arena<POINT>();
    final rect = arena<RECT>();
    if (!GetCursorPos(cursor).value || !GetWindowRect(_hwnd, rect).value) {
      _moveStart = null;
      return;
    }
    _moveStart = (
      cursorX: cursor.ref.x,
      cursorY: cursor.ref.y,
      left: rect.ref.left,
      top: rect.ref.top,
    );
  });

  @override
  void moveWithCursor() {
    final start = _moveStart;
    if (start == null) return;
    using((arena) {
      final cursor = arena<POINT>();
      if (!GetCursorPos(cursor).value) return;
      SetWindowPos(
        _hwnd,
        HWND_TOPMOST,
        start.left + cursor.ref.x - start.cursorX,
        start.top + cursor.ref.y - start.cursorY,
        0,
        0,
        SWP_NOSIZE | SWP_NOACTIVATE,
      );
    });
  }

  @override
  void endMove() => _moveStart = null;

  @override
  void setClickable({required bool clickable}) {
    _log.fine('Overlay clickable: $clickable');
    // Click-through keeps forwarding mouse movement (`forward: true`), so
    // Flutter's MouseRegion still sees the cursor enter and leave the panel.
    final ok = clickable
        ? _window.setIgnoreMouseEvents(false, false)
        : _window.setIgnoreMouseEvents(true, true);
    if (!ok) _log.warning('Could not set the overlay clickable: $clickable');
  }

  /// Places the overlay right of the cursor, or left of it when there is no
  /// room, kept inside the work area of the cursor's monitor. Physical pixels.
  (int, int) _positionNearCursor() {
    return using((arena) {
      final cursor = arena<POINT>();
      GetCursorPos(cursor);
      final windowRect = arena<RECT>();
      GetWindowRect(_hwnd, windowRect);
      final width = windowRect.ref.right - windowRect.ref.left;
      final height = windowRect.ref.bottom - windowRect.ref.top;

      final info = arena<MONITORINFO>()..ref.cbSize = sizeOf<MONITORINFO>();
      final monitor = MonitorFromPoint(cursor.ref, MONITOR_DEFAULTTONEAREST);
      if (!GetMonitorInfo(monitor, info)) {
        return (cursor.ref.x + _cursorGap, cursor.ref.y);
      }
      final work = info.ref.rcWork;

      var x = cursor.ref.x + _cursorGap;
      if (x + width > work.right) x = cursor.ref.x - _cursorGap - width;
      x = math.max(work.left, x);
      final lowestTop = math.max(work.top, work.bottom - height);
      final y = math.min(
        math.max(work.top, cursor.ref.y - height ~/ 4),
        lowestTop,
      );
      return (x, y);
    });
  }

  /// Logs whether the overlay styles took effect, for the Phase 0 spike.
  void _checkExtendedStyles() {
    final exStyle = WINDOW_EX_STYLE(GetWindowLongPtr(_hwnd, GWL_EXSTYLE).value);
    final styles = {
      'WS_EX_NOACTIVATE': exStyle.has(WS_EX_NOACTIVATE),
      'WS_EX_TRANSPARENT': exStyle.has(WS_EX_TRANSPARENT),
      'WS_EX_LAYERED': exStyle.has(WS_EX_LAYERED),
      'WS_EX_TOPMOST': exStyle.has(WS_EX_TOPMOST),
    };
    final missing = [
      for (final MapEntry(:key, :value) in styles.entries)
        if (!value) key,
    ];
    if (missing.isEmpty) {
      _log.info('Overlay window styles OK: ${styles.keys.join(', ')}');
    } else {
      _log.warning('Overlay window is missing ${missing.join(', ')}');
    }
  }
}
