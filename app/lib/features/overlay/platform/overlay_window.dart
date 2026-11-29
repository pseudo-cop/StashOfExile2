import 'dart:ui';

/// Controls the overlay window. A platform service, so the overlay cubit can
/// be tested without a real window.
abstract interface class OverlayWindow {
  /// Makes the window an overlay: frameless, transparent, always on top,
  /// click-through, never activated, and hidden from the taskbar.
  ///
  /// While click-through, mouse movement is still reported to Flutter, so
  /// the UI can tell when the cursor is over its panel.
  void initialize();

  /// Turns click-through off ([clickable] true), so the panel's buttons can
  /// be clicked, or back on. The window never takes keyboard focus either
  /// way.
  void setClickable({required bool clickable});

  /// Shows the window next to the mouse cursor without activating it, so
  /// the game keeps keyboard focus.
  void showNearCursor();

  /// Lets the window take keyboard focus and brings it to the front, so the
  /// search form can be typed into. Remembers the window that had focus
  /// (the game) for [releaseFocus].
  void takeFocus();

  /// Gives keyboard focus back to the window that had it before
  /// [takeFocus], and makes the window non-activating again. Does nothing
  /// when the window did not take focus.
  void releaseFocus();

  /// Hides the window, gives back focus if it had taken it, and makes it
  /// click-through again.
  void hide();

  /// The mouse cursor's position in the window, in logical pixels (the
  /// same coordinates as the Flutter UI). Null when it cannot be read.
  Offset? cursorInWindow();

  /// Starts moving the window with the mouse: remembers where the cursor
  /// and the window are now.
  void beginMove();

  /// Moves the window by as much as the cursor moved since [beginMove],
  /// without activating it. Does nothing outside a move.
  void moveWithCursor();

  /// Ends the move.
  void endMove();
}
