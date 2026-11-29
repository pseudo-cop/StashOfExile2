import 'package:logging/logging.dart';
import 'package:poe_core/src/features/settings/data/dtos/app_settings_dto.dart';
import 'package:poe_core/src/features/settings/domain/entities/app_settings.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

final _log = Logger('settings');

/// The settings in [dto]; a missing or unknown value takes its default.
AppSettings settingsFromDto(AppSettingsDto dto) {
  const defaults = AppSettings();
  ListingStatus? status;
  if (dto.listingStatus case final name?) {
    status = ListingStatus.values.asNameMap()[name];
    if (status == null) {
      _log.warning('Unknown listing status "$name" in the settings');
    }
  }
  return AppSettings(
    league: dto.league,
    listingStatus: status ?? defaults.listingStatus,
    rollFraction: dto.rollFraction ?? defaults.rollFraction,
    autoHideSeconds: dto.autoHideSeconds ?? defaults.autoHideSeconds,
    checkForUpdates: dto.checkForUpdates ?? defaults.checkForUpdates,
  );
}

/// [settings] as stored.
AppSettingsDto settingsToDto(AppSettings settings) => AppSettingsDto(
  league: settings.league,
  listingStatus: settings.listingStatus.name,
  rollFraction: settings.rollFraction,
  autoHideSeconds: settings.autoHideSeconds,
  checkForUpdates: settings.checkForUpdates,
);
