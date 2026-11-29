import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Why an item could not be captured.
enum ItemCaptureFailure {
  /// The game did not put anything on the clipboard in time. Usually no item
  /// was under the cursor, or the game was not the focused window.
  nothingCopied,

  /// Something was copied, but it had no text.
  noText,

  /// The clipboard could not be read.
  clipboardUnavailable,
}

/// Thrown when the hovered item's text cannot be captured.
final class ItemCaptureException extends PoeException {
  /// Creates an exception for [reason], with a developer-facing [message].
  const new(this.reason, super.message);

  /// Why the capture failed.
  final ItemCaptureFailure reason;

  @override
  String toString() => 'ItemCaptureException(${reason.name}): $message';
}
