import 'package:poe_core/src/core/errors/poe_exception.dart';

/// Thrown when a trade request would have to wait too long for the rate
/// limit, or the site answered `429 Too Many Requests`.
final class TradeRateLimitedException extends PoeException {
  /// Creates the exception; [retryAfter] is how long until a request may be
  /// made again.
  const new(super.message, {required this.retryAfter});

  /// How long until a request may be made again.
  final Duration retryAfter;

  @override
  String toString() =>
      'TradeRateLimitedException(retry after ${retryAfter.inSeconds} s): '
      '$message';
}
