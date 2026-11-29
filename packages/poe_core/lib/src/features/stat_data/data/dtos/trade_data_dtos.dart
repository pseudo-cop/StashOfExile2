import 'package:json_annotation/json_annotation.dart';

part 'trade_data_dtos.g.dart';

/// Response of `GET /api/trade2/data/stats`.
@JsonSerializable(createToJson: false)
class StatsResponseDto {
  /// Creates the DTO.
  const new({required this.result});

  /// Parses the response JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$StatsResponseDtoFromJson(json);

  /// Stat groups: pseudo, explicit, implicit, and so on.
  final List<StatGroupDto> result;
}

/// One stat group, such as `explicit`.
@JsonSerializable(createToJson: false)
class StatGroupDto {
  /// Creates the DTO.
  const new({required this.id, required this.entries});

  /// Parses the group JSON.
  factory fromJson(Map<String, dynamic> json) => _$StatGroupDtoFromJson(json);

  /// The group id, such as `explicit`.
  final String id;

  /// The stats in this group.
  final List<StatEntryDto> entries;
}

/// One stat, such as `{"id": "explicit.stat_1050105434",
/// "text": "# to maximum Mana", "type": "explicit"}`.
@JsonSerializable(createToJson: false)
class StatEntryDto {
  /// Creates the DTO.
  const new({required this.id, required this.text});

  /// Parses the stat JSON.
  factory fromJson(Map<String, dynamic> json) => _$StatEntryDtoFromJson(json);

  /// The stat id used in queries.
  final String id;

  /// The stat text with `#` for numbers.
  final String text;
}

/// Response of `GET /api/trade2/data/items`.
@JsonSerializable(createToJson: false)
class ItemsResponseDto {
  /// Creates the DTO.
  const new({required this.result});

  /// Parses the response JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$ItemsResponseDtoFromJson(json);

  /// Item groups: accessory, armour, weapon, and so on.
  final List<ItemGroupDto> result;
}

/// One item group, such as `accessory`.
@JsonSerializable(createToJson: false)
class ItemGroupDto {
  /// Creates the DTO.
  const new({required this.id, required this.entries});

  /// Parses the group JSON.
  factory fromJson(Map<String, dynamic> json) => _$ItemGroupDtoFromJson(json);

  /// The group id, such as `accessory`.
  final String id;

  /// The items in this group.
  final List<ItemEntryDto> entries;
}

/// One item, such as `{"type": "Gold Ring"}` or a unique
/// `{"type": "Gold Ring", "name": "Andvarius", "flags": {"unique": true}}`.
@JsonSerializable(createToJson: false)
class ItemEntryDto {
  /// Creates the DTO.
  const new({required this.type, this.name, this.flags, this.disc});

  /// Parses the item JSON.
  factory fromJson(Map<String, dynamic> json) => _$ItemEntryDtoFromJson(json);

  /// The base type.
  final String type;

  /// The unique's name.
  final String? name;

  /// Flags, such as `unique`.
  final ItemFlagsDto? flags;

  /// Discriminator, such as `legacy`.
  final String? disc;
}

/// The `flags` object of an item entry.
@JsonSerializable(createToJson: false)
class ItemFlagsDto {
  /// Creates the DTO.
  const new({this.unique = false});

  /// Parses the flags JSON.
  factory fromJson(Map<String, dynamic> json) => _$ItemFlagsDtoFromJson(json);

  /// Whether the item is unique.
  final bool unique;
}

/// Response of `GET /api/trade2/data/leagues`.
@JsonSerializable(createToJson: false)
class LeaguesResponseDto {
  /// Creates the DTO.
  const new({required this.result});

  /// Parses the response JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$LeaguesResponseDtoFromJson(json);

  /// The leagues.
  final List<LeagueDto> result;
}

/// One league, such as `{"id": "Standard", "realm": "poe2",
/// "text": "Standard"}`.
@JsonSerializable(createToJson: false)
class LeagueDto {
  /// Creates the DTO.
  const new({required this.id, required this.realm, required this.text});

  /// Parses the league JSON.
  factory fromJson(Map<String, dynamic> json) => _$LeagueDtoFromJson(json);

  /// The league id.
  final String id;

  /// The realm, `poe2` for Path of Exile 2.
  final String realm;

  /// The display name.
  final String text;
}
