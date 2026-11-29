import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Thrown when text is not an item copy at all, for example when the
/// clipboard held something else.
///
/// Unknown lines inside a real item do not throw: the parser records them.
final class ItemParseException extends PoeException {
  /// Creates the exception with a developer-facing [message].
  const new(super.message);

  @override
  String toString() => 'ItemParseException: $message';
}
