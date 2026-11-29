import 'dart:async';

/// Lets one action through per physical key press.
///
/// Windows repeats a global hotkey while its key is held. GGG's policy allows
/// one clipboard read per key press, so every repeat after the first must be
/// ignored until the key is released.
///
/// The gate closes on the first key-down and polls `isKeyDown` until the key
/// is released, then opens again.
class SinglePressGate {
  /// Creates a gate that polls [_isKeyDown] every [_pollInterval].
  new({
    required this._isKeyDown,
    this._pollInterval = const Duration(milliseconds: 30),
  });

  final bool Function() _isKeyDown;
  final Duration _pollInterval;
  Timer? _releasePoll;

  /// Whether the key is currently held from an accepted press.
  bool get isHeld => _releasePoll != null;

  /// Call on every key-down event. Returns `true` only for the event that
  /// starts a new press, and `false` for auto-repeats of a held key.
  bool tryPress() {
    if (isHeld) return false;
    _releasePoll = Timer.periodic(_pollInterval, (timer) {
      if (!_isKeyDown()) {
        timer.cancel();
        _releasePoll = null;
      }
    });
    return true;
  }

  /// Stops polling and opens the gate.
  void dispose() {
    _releasePoll?.cancel();
    _releasePoll = null;
  }
}
