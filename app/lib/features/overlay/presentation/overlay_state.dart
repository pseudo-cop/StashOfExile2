import 'package:flutter/foundation.dart';

/// What the overlay shows.
@immutable
sealed class OverlayViewState {
  const new();
}

/// The overlay is hidden.
final class OverlayHidden extends OverlayViewState {
  /// Creates the hidden state.
  const new();

  @override
  bool operator ==(Object other) => other is OverlayHidden;

  @override
  int get hashCode => (OverlayHidden).hashCode;
}

/// An item is being copied from the game.
final class OverlayCapturing extends OverlayViewState {
  /// Creates the capturing state.
  const new();

  @override
  bool operator ==(Object other) => other is OverlayCapturing;

  @override
  int get hashCode => (OverlayCapturing).hashCode;
}

/// The overlay shows the captured item text.
final class OverlayShowingItem extends OverlayViewState {
  /// Creates the state for [itemText].
  const new(this.itemText);

  /// The item's text, as the game copied it.
  final String itemText;

  @override
  bool operator ==(Object other) =>
      other is OverlayShowingItem && other.itemText == itemText;

  @override
  int get hashCode => itemText.hashCode;
}

/// The overlay shows why the capture failed.
final class OverlayFailure extends OverlayViewState {
  /// Creates the state for [message].
  const new(this.message);

  /// What went wrong, for the user.
  final String message;

  @override
  bool operator ==(Object other) =>
      other is OverlayFailure && other.message == message;

  @override
  int get hashCode => message.hashCode;
}
