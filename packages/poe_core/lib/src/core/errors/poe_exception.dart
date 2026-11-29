/// Base class for every exception `poe_core` throws.
///
/// Blocs catch these and map them to explicit error states, so raw
/// exceptions never reach widgets.
abstract class PoeException implements Exception {
  /// Creates an exception with a developer-facing [message].
  const new(this.message);

  /// What went wrong, for logs. Not shown to users as is.
  final String message;
}
