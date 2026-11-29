import 'dart:ui';

import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';

/// An [ItemTextSource] that returns or throws whatever [next] produces.
class FakeItemTextSource implements ItemTextSource {
  /// Creates a source that copies [text].
  new([String text = 'Item Class: Rings'])
    : next = (() async => text);

  /// Produces the next copy's result.
  Future<String> Function() next;

  @override
  Future<String> copyItemText() => next();
}

/// An [OverlayWindow] that counts calls instead of touching a real window.
class FakeOverlayWindow implements OverlayWindow {
  /// How often the overlay was shown.
  int shown = 0;

  /// How often the overlay was hidden.
  int hidden = 0;

  /// Every `setClickable` value, in order.
  final clickable = <bool>[];

  @override
  void initialize() {}

  @override
  void showNearCursor() => shown++;

  @override
  void hide() => hidden++;

  @override
  void setClickable({required bool clickable}) => this.clickable.add(clickable);

  /// What [cursorInWindow] returns.
  Offset? cursor;

  @override
  Offset? cursorInWindow() => cursor;
}
