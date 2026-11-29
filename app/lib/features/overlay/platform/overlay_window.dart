/// Controls the overlay window. A platform service, so the overlay cubit can
/// be tested without a real window.
abstract interface class OverlayWindow {
  /// Makes the window an overlay: frameless, transparent, always on top,
  /// click-through, never activated, and hidden from the taskbar.
  void initialize();

  /// Shows the window next to the mouse cursor without activating it, so
  /// the game keeps keyboard focus.
  void showNearCursor();

  /// Hides the window.
  void hide();
}
