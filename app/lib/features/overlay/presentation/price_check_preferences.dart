import 'package:flutter/foundation.dart';
import 'package:poe_core/poe_core.dart';

/// What the user's settings decide for one price check: where to search,
/// how to build the search, and how long the prices stay up.
///
/// The overlay reads these at each capture, so a settings change applies to
/// the next price check.
@immutable
class PriceCheckPreferences {
  /// Creates the preferences.
  const new({
    required this.league,
    this.searchOptions = const SearchOptions(),
    this.autoHide = const Duration(seconds: AppSettings.defaultAutoHideSeconds),
  });

  /// The trade league to search.
  final String league;

  /// The roll share and listing status for the search.
  final SearchOptions searchOptions;

  /// How long the prices stay up before the overlay hides itself.
  final Duration autoHide;

  @override
  bool operator ==(Object other) =>
      other is PriceCheckPreferences &&
      other.league == league &&
      other.searchOptions == searchOptions &&
      other.autoHide == autoHide;

  @override
  int get hashCode => Object.hash(league, searchOptions, autoHide);
}
