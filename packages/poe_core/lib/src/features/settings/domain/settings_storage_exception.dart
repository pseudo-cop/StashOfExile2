import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Thrown when the settings cannot be read from or written to storage.
final class SettingsStorageException extends PoeException {
  /// Creates the exception with a developer-facing [message].
  const new(super.message, {this.cause});

  /// The underlying error, for logs.
  final Object? cause;

  @override
  String toString() =>
      'SettingsStorageException: $message${cause == null ? '' : ' ($cause)'}';
}
