import 'package:json_annotation/json_annotation.dart';

part 'app_settings_dto.g.dart';

/// The settings as stored: one JSON document in the `settings` table.
///
/// Every field is optional, so a document written by an older or newer
/// version still reads; missing or unknown values fall back to defaults.
@JsonSerializable(includeIfNull: false)
class AppSettingsDto {
  /// Creates the DTO.
  const new({
    this.league,
    this.listingStatus,
    this.rollFraction,
    this.autoHideSeconds,
    this.checkForUpdates,
  });

  /// Parses the stored JSON.
  factory fromJson(Map<String, dynamic> json) => _$AppSettingsDtoFromJson(json);

  /// The trade league id.
  final String? league;

  /// The listing status, as `ListingStatus.name`.
  final String? listingStatus;

  /// The share of each roll used as the search's lower bound.
  final double? rollFraction;

  /// Seconds before the prices hide.
  final int? autoHideSeconds;

  /// Whether to look for a newer version at startup.
  final bool? checkForUpdates;

  /// The JSON to store.
  Map<String, dynamic> toJson() => _$AppSettingsDtoToJson(this);
}
