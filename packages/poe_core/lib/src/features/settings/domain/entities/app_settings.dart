import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/search_options.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

part 'app_settings.freezed.dart';

/// The user's settings for price checks and the overlay.
@freezed
abstract class AppSettings with _$AppSettings {
  /// Creates the settings; every field has a default.
  const factory({
    /// The trade league to search, as the trade site's league id, such as
    /// `Forbidden Rites`. Null searches the app's default league.
    String? league,

    /// Which listings a price check includes.
    @Default(ListingStatus.securable) ListingStatus listingStatus,

    /// The share of each modifier roll used as the search's lower bound:
    /// 0.9 finds items with at least 90% of the captured item's roll.
    @Default(AppSettings.defaultRollFraction) double rollFraction,

    /// How long the prices stay up before the overlay hides itself, in
    /// seconds.
    @Default(AppSettings.defaultAutoHideSeconds) int autoHideSeconds,

    /// Whether the app asks GitHub for a newer version when it starts.
    /// Updates are only downloaded and installed when the user says so.
    @Default(true) bool checkForUpdates,
  }) = _AppSettings;

  const new _();

  /// The default [rollFraction].
  static const double defaultRollFraction = SearchOptions.defaultRollFraction;

  /// The smallest [rollFraction] the settings accept.
  static const minRollFraction = 0.5;

  /// The largest [rollFraction]: the item's exact roll.
  static const maxRollFraction = 1.0;

  /// The default [autoHideSeconds].
  static const defaultAutoHideSeconds = 10;

  /// The shortest [autoHideSeconds] the settings accept.
  static const minAutoHideSeconds = 3;

  /// The longest [autoHideSeconds] the settings accept.
  static const maxAutoHideSeconds = 60;

  /// The search options these settings choose.
  SearchOptions get searchOptions =>
      SearchOptions(rollFraction: rollFraction, listingStatus: listingStatus);

  /// These settings with every value inside its allowed range.
  AppSettings clamped() => copyWith(
    rollFraction: rollFraction.isNaN
        ? defaultRollFraction
        : rollFraction.clamp(minRollFraction, maxRollFraction),
    autoHideSeconds: autoHideSeconds.clamp(
      minAutoHideSeconds,
      maxAutoHideSeconds,
    ),
  );
}
