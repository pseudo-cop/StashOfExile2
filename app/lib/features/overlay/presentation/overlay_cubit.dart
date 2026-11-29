import 'dart:async';
import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';

/// Captures the hovered item on the hotkey and shows it in the overlay,
/// which hides itself after [autoHide].
class OverlayCubit extends Cubit<OverlayViewState> {
  /// Creates the cubit. Prices are searched in [league].
  new({
    required this._captureItemText,
    required this._preparePriceCheck,
    required this._searchListings,
    required this._window,
    required this.league,
    this.autoHide = const Duration(seconds: 10),
  }) : super(const OverlayHidden());

  /// The trade league prices are searched in.
  final String league;

  /// How long the overlay stays up after a capture.
  final Duration autoHide;

  final CaptureItemText _captureItemText;
  final PreparePriceCheck _preparePriceCheck;
  final SearchListings _searchListings;
  final OverlayWindow _window;

  /// Counts captures, so a search that finishes after a newer capture (or
  /// after the overlay was closed) is ignored.
  int _captureId = 0;
  Timer? _hideTimer;

  static final _log = Logger('overlay');

  /// Captures the hovered item, shows the overlay and prices the item.
  /// Ignored while a capture is already running.
  Future<void> captureItem() async {
    if (state is OverlayCapturing) return;
    _hideTimer?.cancel();
    final captureId = ++_captureId;
    emit(const OverlayCapturing());

    final OverlayPriceCheck check;
    try {
      final text = await _captureItemText();
      _log.info('Captured item text (${text.length} characters)');
      final prepared = await _preparePriceCheck(text);
      check = OverlayPriceCheck(
        captureId: captureId,
        item: prepared.item,
        built: prepared.built,
        league: league,
        status: .searching,
      );
    } on ItemCaptureException catch (error) {
      _log.info('Item capture failed: $error');
      _show(OverlayFailure(_messageFor(error.reason), captureId: captureId));
      return;
    } on ItemParseException catch (error) {
      _log.info('Not an item: $error');
      _show(
        OverlayFailure(
          'That does not look like an item. Hover an item in game, then '
          'press Ctrl+D.',
          captureId: captureId,
        ),
      );
      return;
    } on StatDataUnavailableException catch (error) {
      _log.warning('No trade data', error);
      _show(
        OverlayFailure(
          'The trade data is not downloaded yet. Check the internet '
          'connection and try again.',
          captureId: captureId,
        ),
      );
      return;
    }

    _show(check);
    final finished = await _search(check);
    // A newer capture, or closing the overlay, makes this result stale.
    if (captureId != _captureId || state != check) return;
    emit(finished);
    if (!_isPointerOverPanel) _startHideTimer();
  }

  /// Runs [check]'s search and returns the finished state.
  Future<OverlayPriceCheck> _search(OverlayPriceCheck check) async {
    try {
      final result = await _searchListings(check.built.query, league: league);
      _log.info('Price check: ${result.total} listings in $league');
      return check.finished(result: result);
    } on TradeRateLimitedException catch (error) {
      _log.info('Price check rate limited: $error');
      return check.finished(
        message:
            'The trade site asks for a pause. Try again in '
            '${error.retryAfter.inSeconds + 1} s.',
      );
    } on TradeApiException catch (error) {
      _log.warning('Price check failed', error);
      return check.finished(
        message: 'Could not reach the trade site. Try again later.',
      );
    }
  }

  void _show(OverlayViewState state) {
    emit(state);
    _window.showNearCursor();
    _isPointerOverPanel = false;
    _startHideTimer();
  }

  bool _isPointerOverPanel = false;

  /// Call when the mouse enters ([isOver] true) or leaves the panel.
  /// [panelRect] is the panel's area in the window, in logical pixels.
  ///
  /// While the mouse is over the panel, the window accepts clicks (for the
  /// close button) and the auto-hide is paused; it restarts in full when the
  /// mouse leaves.
  ///
  /// A leave is ignored while the real cursor is still inside [panelRect].
  /// Windows reports a false leave right after the window turns clickable:
  /// Flutter asked to be told when the mouse leaves while the window was
  /// still click-through, and Windows does not count a click-through window
  /// as being under the cursor. Without this check the window would flip
  /// back to click-through and clicks would go to the game.
  void setPointerOverPanel({required bool isOver, Rect? panelRect}) {
    if (state is OverlayHidden || isOver == _isPointerOverPanel) return;
    if (!isOver && panelRect != null) {
      final cursor = _window.cursorInWindow();
      if (cursor != null && panelRect.contains(cursor)) {
        _log.fine('Ignored a mouse leave: the cursor is still on the panel');
        return;
      }
    }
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
    _captureId++;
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
