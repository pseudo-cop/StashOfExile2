import 'package:flutter/foundation.dart';
import 'package:poe_core/poe_core.dart';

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

/// The settings panel, opened from the tray.
final class OverlaySettingsOpen extends OverlayViewState {
  /// Creates the state; [id] tells one opening from the next.
  const new({required this.id});

  /// Which opening this is; the panel is rebuilt for each new one.
  final int id;

  @override
  bool operator ==(Object other) =>
      other is OverlaySettingsOpen && other.id == id;

  @override
  int get hashCode => Object.hash(OverlaySettingsOpen, id);
}

/// The editable search form for a captured item (Ctrl+Alt+D).
final class OverlaySearchForm extends OverlayViewState {
  /// Creates the state.
  const new({
    required this.captureId,
    required this.item,
    required this.built,
    required this.query,
    required this.league,
  });

  /// Which capture this is; the panel is rebuilt for each new one.
  final int captureId;

  /// The parsed item.
  final ParsedItem item;

  /// The search built for the item, before the user's edits.
  final BuiltTradeQuery built;

  /// The search as the user has edited it.
  final TradeSearchQuery query;

  /// The league to search.
  final String league;

  /// This form with [query] as the edited search.
  OverlaySearchForm withQuery(TradeSearchQuery query) => OverlaySearchForm(
    captureId: captureId,
    item: item,
    built: built,
    query: query,
    league: league,
  );

  @override
  bool operator ==(Object other) =>
      other is OverlaySearchForm &&
      other.captureId == captureId &&
      other.item == item &&
      other.built == built &&
      other.query == query &&
      other.league == league;

  @override
  int get hashCode => Object.hash(captureId, item, built, query, league);
}

/// How far a price check has got.
enum PriceCheckStatus {
  /// The search is running.
  searching,

  /// The search finished; the result is in [OverlayPriceCheck.result].
  done,

  /// The search failed; the reason is in [OverlayPriceCheck.message].
  failed,
}

/// A price check for a captured item.
final class OverlayPriceCheck extends OverlayViewState {
  /// Creates the state.
  const new({
    required this.captureId,
    required this.item,
    required this.built,
    required this.league,
    required this.status,
    this.result,
    this.message,
    this.form,
  });

  /// Which capture this is; the panel is rebuilt for each new one.
  final int captureId;

  /// The parsed item.
  final ParsedItem item;

  /// The search for the item.
  final BuiltTradeQuery built;

  /// The search form this check was run from (Ctrl+Alt+D), with the user's
  /// edits; null for a direct price check (Ctrl+D).
  final OverlaySearchForm? form;

  /// The league searched.
  final String league;

  /// How far the check has got.
  final PriceCheckStatus status;

  /// The search result, once [status] is done.
  final TradeSearchResult? result;

  /// Why the search failed, when [status] is failed.
  final String? message;

  /// This state with the search's outcome.
  OverlayPriceCheck finished({TradeSearchResult? result, String? message}) =>
      OverlayPriceCheck(
        captureId: captureId,
        item: item,
        built: built,
        league: league,
        status: result != null ? .done : .failed,
        result: result,
        message: message,
        form: form,
      );

  @override
  bool operator ==(Object other) =>
      other is OverlayPriceCheck &&
      other.captureId == captureId &&
      other.item == item &&
      other.built == built &&
      other.league == league &&
      other.status == status &&
      other.result == result &&
      other.message == message &&
      other.form == form;

  @override
  int get hashCode => Object.hash(
    captureId,
    item,
    built,
    league,
    status,
    result,
    message,
    form,
  );
}

/// The overlay shows why there is nothing to price.
final class OverlayFailure extends OverlayViewState {
  /// Creates the state for [message].
  const new(this.message, {this.captureId = 0});

  /// What went wrong, for the user.
  final String message;

  /// Which capture this is; the panel is rebuilt for each new one.
  final int captureId;

  @override
  bool operator ==(Object other) =>
      other is OverlayFailure &&
      other.message == message &&
      other.captureId == captureId;

  @override
  int get hashCode => Object.hash(message, captureId);
}
