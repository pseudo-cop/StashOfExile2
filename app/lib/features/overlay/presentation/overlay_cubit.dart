import 'dart:async';
import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:poe_core/poe_core.dart';
import 'package:stashofexile2/features/overlay/platform/link_opener.dart';
import 'package:stashofexile2/features/overlay/platform/overlay_window.dart';
import 'package:stashofexile2/features/overlay/presentation/overlay_state.dart';
import 'package:stashofexile2/features/overlay/presentation/price_check_preferences.dart';

/// Captures the hovered item on a hotkey and shows its prices (Ctrl+D) or
/// the editable search form (Ctrl+Alt+D), and shows the settings from the
/// tray. The prices hide themselves after the preferred delay; the form and
/// the settings stay until they are closed.
class OverlayCubit extends Cubit<OverlayViewState> {
  /// Creates the cubit. `preferences` is read at each capture, so settings
  /// changes apply to the next price check.
  new({
    required this._captureItemText,
    required this._preparePriceCheck,
    required this._searchListings,
    required this._window,
    required this._preferences,
    required this._linkOpener,
  }) : super(const OverlayHidden());

  final LinkOpener _linkOpener;

  final PriceCheckPreferences Function() _preferences;
  final CaptureItemText _captureItemText;
  final PreparePriceCheck _preparePriceCheck;
  final SearchListings _searchListings;
  final OverlayWindow _window;

  /// Counts captures, so a search that finishes after a newer capture (or
  /// after the overlay was closed) is ignored.
  int _captureId = 0;
  Timer? _hideTimer;

  static final _log = Logger('overlay');

  /// Captures the hovered item, shows the overlay and prices the item
  /// (Ctrl+D). Ignored while a capture is already running.
  Future<void> captureItem() async {
    final preferences = _preferences();
    final captured = await _capture(preferences);
    if (captured == null) return;
    final (captureId, prepared) = captured;
    final check = OverlayPriceCheck(
      captureId: captureId,
      item: prepared.item,
      built: prepared.built,
      league: preferences.league,
      status: .searching,
    );
    _show(check);
    await _searchAndShow(check);
  }

  /// Captures the hovered item and shows the editable search form, prefilled
  /// from it (Ctrl+Alt+D). Ignored while a capture is already running.
  ///
  /// The form takes keyboard focus, so values can be typed, and does not
  /// hide itself; [submitSearch] or [hide] gives focus back to the game.
  Future<void> openSearchForm() async {
    final preferences = _preferences();
    final captured = await _capture(preferences);
    if (captured == null) return;
    final (captureId, prepared) = captured;
    _showWithFocus(
      OverlaySearchForm(
        captureId: captureId,
        item: prepared.item,
        built: prepared.built,
        query: prepared.built.query,
        league: preferences.league,
      ),
    );
  }

  /// Shows the settings panel (from the tray). Like the form, it takes
  /// keyboard focus and stays until it is closed. Ignored while an item is
  /// being captured.
  void openSettings() {
    if (state is OverlayCapturing) return;
    _hideTimer?.cancel();
    _showWithFocus(OverlaySettingsOpen(id: ++_captureId));
  }

  void _showWithFocus(OverlayViewState state) {
    emit(state);
    _window
      ..showNearCursor()
      ..takeFocus();
    _isPointerOverPanel = false;
  }

  /// Switches the form's stat filter at [index] on ([enabled] true) or off.
  void setStatEnabled(int index, {required bool enabled}) =>
      _editStat(index, (filter) => filter.copyWith(disabled: !enabled));

  /// Sets the lower bound of the form's stat filter at [index]; null is no
  /// bound. Setting a bound switches the filter on.
  void setStatMin(int index, double? min) => _editStat(
    index,
    (filter) =>
        filter.copyWith(min: min, disabled: min == null && filter.disabled),
  );

  /// Sets the upper bound of the form's stat filter at [index]; null is no
  /// bound. Setting a bound switches the filter on.
  void setStatMax(int index, double? max) => _editStat(
    index,
    (filter) =>
        filter.copyWith(max: max, disabled: max == null && filter.disabled),
  );

  /// For a fractured or desecrated modifier: searches it only with that
  /// origin ([required] true) or with any origin. Ignored for other stats.
  void setStatOriginRequired(int index, {required bool required}) =>
      _editStat(index, (filter) {
        final origin = filter.origin;
        if (origin == null) return filter;
        return filter.copyWith(id: required ? origin.originId : origin.anyId);
      });

  /// Switches the form's quality, item level or rune socket filter on
  /// ([enabled] true) or off.
  void setItemFilterEnabled(ItemFilterField field, {required bool enabled}) =>
      _editItemFilter(field, (filter) => filter.copyWith(disabled: !enabled));

  /// Sets the minimum of the form's quality, item level or rune socket
  /// filter; null is no minimum. Setting one switches the filter on.
  void setItemFilterMin(ItemFilterField field, int? min) => _editItemFilter(
    field,
    (filter) =>
        filter.copyWith(min: min, disabled: min == null && filter.disabled),
  );

  /// Sets whether the item must be corrupted (true), must not be (false), or
  /// either (null).
  void setCorrupted({required bool? corrupted}) =>
      _editQuery((query) => query.copyWith(corrupted: corrupted));

  /// Sets the rarity filter; null searches any rarity.
  void setRarity(RarityFilter? rarity) =>
      _editQuery((query) => query.copyWith(rarity: rarity));

  /// Searches the item's base type ([enabled] true) or any base.
  void setBaseTypeEnabled({required bool enabled}) {
    final form = state;
    if (form is! OverlaySearchForm) return;
    _editQuery(
      (query) => query.copyWith(type: enabled ? form.built.query.type : null),
    );
  }

  /// Runs the form's search and shows the prices as Ctrl+D does. Focus goes
  /// back to the game right away; the results do not take it.
  Future<void> submitSearch() async {
    final form = state;
    if (form is! OverlaySearchForm) return;
    _window.releaseFocus();
    final check = OverlayPriceCheck(
      captureId: form.captureId,
      item: form.item,
      built: form.built.copyWith(query: form.query),
      league: form.league,
      status: .searching,
      form: form,
    );
    emit(check);
    _startHideTimerUnlessHovered();
    await _searchAndShow(check);
  }

  /// Goes back from a price check to the search form it was run from, with
  /// the edits kept, so other filters can be picked. The form takes
  /// keyboard focus again. A search still running is dropped.
  void backToSearchForm() {
    final check = state;
    if (check is! OverlayPriceCheck) return;
    final form = check.form;
    if (form == null) return;
    _hideTimer?.cancel();
    emit(form);
    _window.takeFocus();
  }

  /// Opens the finished price check's search on the trade website, where
  /// all listings, the site's filters and whispers are, then hides the
  /// overlay: the browser comes to the front.
  void openOnTradeSite() {
    final check = state;
    if (check is! OverlayPriceCheck) return;
    final result = check.result;
    if (result == null) return;
    final url = tradeSearchPageUrl(
      league: result.league,
      queryId: result.queryId,
    );
    _log.info('Opening the search on the trade site');
    if (_linkOpener.open(url)) hide();
  }

  /// Edits one item filter; an item without one starts from a switched-off
  /// filter with no bounds.
  void _editItemFilter(
    ItemFilterField field,
    RangeFilter Function(RangeFilter) edit,
  ) => _editQuery((query) {
    const off = RangeFilter(disabled: true);
    return switch (field) {
      .quality => query.copyWith(quality: edit(query.quality ?? off)),
      .itemLevel => query.copyWith(itemLevel: edit(query.itemLevel ?? off)),
      .runeSockets => query.copyWith(
        runeSockets: edit(query.runeSockets ?? off),
      ),
    };
  });

  void _editStat(int index, StatFilter Function(StatFilter) edit) =>
      _editQuery((query) {
        if (index < 0 || index >= query.stats.length) return query;
        return query.copyWith(
          stats: [
            for (final (i, filter) in query.stats.indexed)
              if (i == index) edit(filter) else filter,
          ],
        );
      });

  void _editQuery(TradeSearchQuery Function(TradeSearchQuery) edit) {
    final form = state;
    if (form is! OverlaySearchForm) return;
    emit(form.withQuery(edit(form.query)));
  }

  /// Copies the hovered item and prepares its search. Returns null, after
  /// showing why, when that fails, and when a capture is already running.
  Future<(int, PreparedPriceCheck)?> _capture(
    PriceCheckPreferences preferences,
  ) async {
    if (state is OverlayCapturing) return null;
    _hideTimer?.cancel();
    // An open form has focus: the game must have it back to receive the
    // copy shortcut.
    _window.releaseFocus();
    final captureId = ++_captureId;
    emit(const OverlayCapturing());

    try {
      final text = await _captureItemText();
      _log.info('Captured item text (${text.length} characters)');
      final prepared = await _preparePriceCheck(
        text,
        options: preferences.searchOptions,
      );
      return (captureId, prepared);
    } on ItemCaptureException catch (error) {
      _log.info('Item capture failed: $error');
      _show(OverlayFailure(_messageFor(error.reason), captureId: captureId));
    } on ItemParseException catch (error) {
      _log.info('Not an item: $error');
      _show(
        OverlayFailure(
          'That does not look like an item. Hover an item in game, then '
          'press Ctrl+D.',
          captureId: captureId,
        ),
      );
    } on StatDataUnavailableException catch (error) {
      _log.warning('No trade data', error);
      _show(
        OverlayFailure(
          'The trade data is not downloaded yet. Check the internet '
          'connection and try again.',
          captureId: captureId,
        ),
      );
    }
    return null;
  }

  /// Runs [check]'s search and shows the result, unless a newer capture, or
  /// closing the overlay, made it stale.
  Future<void> _searchAndShow(OverlayPriceCheck check) async {
    final finished = await _search(check);
    if (check.captureId != _captureId || state != check) return;
    emit(finished);
    _startHideTimerUnlessHovered();
  }

  /// Runs [check]'s search and returns the finished state.
  Future<OverlayPriceCheck> _search(OverlayPriceCheck check) async {
    try {
      final league = check.league;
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
    } else if (state is! OverlaySearchForm && state is! OverlaySettingsOpen) {
      // The form and the settings stay until they are closed.
      _startHideTimer();
    }
  }

  /// Starts dragging the panel (and with it the window) with the mouse.
  /// Ignored while the overlay is hidden.
  void beginPanelMove() {
    if (state is OverlayHidden || state is OverlayCapturing) return;
    _window.beginMove();
  }

  /// Moves the panel with the mouse, during a drag.
  void movePanel() => _window.moveWithCursor();

  /// Ends the drag.
  void endPanelMove() => _window.endMove();

  /// Hides the overlay, for example from its close button or Esc in the
  /// form. Gives focus back to the game if the form had it.
  void hide() {
    _captureId++;
    _hideTimer?.cancel();
    _hideTimer = null;
    _isPointerOverPanel = false;
    _window.hide();
    emit(const OverlayHidden());
  }

  void _startHideTimerUnlessHovered() {
    if (!_isPointerOverPanel) _startHideTimer();
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_preferences().autoHide, hide);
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

/// The whole-number item filters the search form can set.
enum ItemFilterField {
  /// Item quality.
  quality,

  /// Item level.
  itemLevel,

  /// Augmentable (rune) sockets.
  runeSockets,
}
