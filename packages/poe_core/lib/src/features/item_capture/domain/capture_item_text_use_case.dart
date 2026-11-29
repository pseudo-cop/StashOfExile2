import 'package:poe_core/src/features/item_capture/domain/item_capture_exception.dart';
import 'package:poe_core/src/features/item_capture/domain/item_text_source.dart';

/// Captures the text of the item under the cursor in game.
class CaptureItemText {
  /// Creates the use case on top of an [ItemTextSource].
  const new(this._source);

  final ItemTextSource _source;

  /// Returns the item text with `\n` line endings and no surrounding
  /// whitespace.
  ///
  /// Throws an [ItemCaptureException] when nothing usable was copied.
  Future<String> call() async {
    final raw = await _source.copyItemText();
    final text = raw.replaceAll('\r\n', '\n').trim();
    if (text.isEmpty) {
      throw const ItemCaptureException(
        ItemCaptureFailure.noText,
        'The clipboard held only whitespace after the copy.',
      );
    }
    return text;
  }
}
