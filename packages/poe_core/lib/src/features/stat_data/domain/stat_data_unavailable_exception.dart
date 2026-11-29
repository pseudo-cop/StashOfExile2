import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Thrown when the trade reference data is neither cached nor downloadable,
/// for example on the first start without an internet connection.
final class StatDataUnavailableException extends PoeException {
  /// Creates the exception with a developer-facing [message].
  const new(super.message);

  @override
  String toString() => 'StatDataUnavailableException: $message';
}
