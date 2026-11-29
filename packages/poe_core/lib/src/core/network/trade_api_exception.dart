import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Thrown when a request to the trade site fails: no connection, a timeout,
/// an error status, or a response that is not the expected JSON.
final class TradeApiException extends PoeException {
  /// Creates the exception. [statusCode] is the HTTP status, when there was
  /// a response.
  const new(super.message, {this.statusCode});

  /// The HTTP status code, or null when no response arrived.
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'TradeApiException: $message'
      : 'TradeApiException($statusCode): $message';
}
