import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

/// Captures the hovered item on the hotkey and shows it in the overlay,
/// which hides itself after [autoHide].
class OverlayCubit extends Cubit<OverlayViewState> {
  /// Creates the cubit.
  new({
    required this._captureItemText,
    required this._window,
    this.autoHide = const Duration(seconds: 10),
  }) : super(const OverlayHidden());

  /// How long the overlay stays up after a capture.
  final Duration autoHide;

  final CaptureItemText _captureItemText;
  final OverlayWindow _window;
  Timer? _hideTimer;

  static final _log = Logger('overlay');

  /// Captures the hovered item and shows the overlay. Ignored while a
  /// capture is already running.
  Future<void> captureItem() async {
    if (state is OverlayCapturing) return;
    _hideTimer?.cancel();
    emit(const OverlayCapturing());

    try {
      final text = await _captureItemText();
      _log.info('Captured item text (${text.length} characters)');
      emit(OverlayShowingItem(text));
    } on ItemCaptureException catch (error) {
      _log.info('Item capture failed: $error');
      emit(OverlayFailure(_messageFor(error.reason)));
    }

    _window.showNearCursor();
    _isPointerOverPanel = false;
    _startHideTimer();
  }

  bool _isPointerOverPanel = false;

  /// Call when the mouse enters ([isOver] true) or leaves the panel.
  ///
  /// While the mouse is over the panel, the window accepts clicks (for the
  /// close button) and the auto-hide is paused; it restarts in full when the
  /// mouse leaves.
  void setPointerOverPanel({required bool isOver}) {
    if (state is OverlayHidden || isOver == _isPointerOverPanel) return;
    _isPointerOverPanel = isOver;
    _window.setClickable(clickable: isOver);
    if (isOver) {
      _hideTimer?.cancel();
    } else {
      _startHideTimer();
    }
  }

  /// Hides the overlay, for example from its close button.
  void hide() {
    _hideTimer?.cancel();
    _hideTimer = null;
    _isPointerOverPanel = false;
    _window.hide();
    emit(const OverlayHidden());
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(autoHide, hide);
  }

  @override
  Future<void> close() {
    _hideTimer?.cancel();
    return super.close();
  }

  static String _messageFor(ItemCaptureFailure reason) => switch (reason) {
    .nothingCopied =>
      'Nothing was copied. Hover an item in game, then press Ctrl+D.',
    .noText => 'The copied item had no text.',
    .clipboardUnavailable =>
      'The clipboard is in use by another app. Try again.',
  };
}
