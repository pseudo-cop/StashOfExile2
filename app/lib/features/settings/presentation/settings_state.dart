import 'package:flutter/foundation.dart';
import 'package:poe_core/poe_core.dart';

/// The settings as the settings panel shows them.
@immutable
class SettingsState {
  /// Creates the state.
  const new({
    required this.defaultLeague,
    this.settings = const AppSettings(),
    this.leagues = const [],
    this.error,
  });

  /// The league searched when the user has not picked one.
  final String defaultLeague;

  /// The current settings. They apply even when saving them failed.
  final AppSettings settings;

  /// The trade site's leagues, for the league choice. Empty until the
  /// trade data has loaded.
  final List<TradeLeague> leagues;

  /// Why the last load or save failed, for the user; null when it worked.
  final String? error;

  /// The league price checks search.
  String get league => settings.league ?? defaultLeague;

  /// The leagues to offer: the trade site's, plus the current league if the
  /// site no longer lists it (so the choice still shows what is used).
  List<TradeLeague> get leagueChoices => [
    if (!leagues.any((l) => l.id == league))
      TradeLeague(id: league, text: league),
    ...leagues,
  ];

  /// This state with the given fields replaced; [error] is cleared unless
  /// given.
  SettingsState copyWith({
    AppSettings? settings,
    List<TradeLeague>? leagues,
    String? error,
  }) => SettingsState(
    defaultLeague: defaultLeague,
    settings: settings ?? this.settings,
    leagues: leagues ?? this.leagues,
    error: error,
  );

  @override
  bool operator ==(Object other) =>
      other is SettingsState &&
      other.defaultLeague == defaultLeague &&
      other.settings == settings &&
      listEquals(other.leagues, leagues) &&
      other.error == error;

  @override
  int get hashCode =>
      Object.hash(defaultLeague, settings, Object.hashAll(leagues), error);
}
