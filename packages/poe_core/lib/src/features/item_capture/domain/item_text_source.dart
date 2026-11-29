/// Gets the text of the item under the cursor in game.
///
/// A platform service: implemented in the app, where the Windows clipboard
/// and simulated key presses are available.
abstract interface class ItemTextSource {
  /// Triggers the game's own item copy once and returns the copied text.
  ///
  /// Reads the clipboard at most once per call.
  ///
  /// Throws an `ItemCaptureException` when nothing usable was copied.
  Future<String> copyItemText();
}
