import 'package:json_annotation/json_annotation.dart';

part 'search_dtos.g.dart';

/// Body of `POST /api/trade2/search/poe2/{league}`, as the trade site sends
/// it, for example
/// `{"query": {"status": {"option": "securable"}, "type": "Ring", ...},
/// "sort": {"price": "asc"}}`.
@JsonSerializable(createFactory: false, explicitToJson: true)
class SearchRequestDto {
  /// Creates the DTO.
  const new({
    required this.query,
    this.sort = const {'price': 'asc'},
  });

  /// The search.
  final SearchQueryDto query;

  /// The sort order; cheapest first.
  final Map<String, String> sort;

  /// The request JSON.
  Map<String, dynamic> toJson() => _$SearchRequestDtoToJson(this);
}

/// The `query` object of a search request.
@JsonSerializable(
  createFactory: false,
  explicitToJson: true,
  includeIfNull: false,
)
class SearchQueryDto {
  /// Creates the DTO.
  const new({
    required this.status,
    required this.stats,
    required this.filters,
    this.name,
    this.type,
  });

  /// `{"option": "securable"}`, and so on.
  final FilterValueDto status;

  /// The unique's name.
  final String? name;

  /// The base type.
  final String? type;

  /// Stat groups; one `and` group.
  final List<SearchStatGroupDto> stats;

  /// Filter groups by id, such as `type_filters` or `misc_filters`.
  final Map<String, FilterGroupDto> filters;

  /// The query JSON.
  Map<String, dynamic> toJson() => _$SearchQueryDtoToJson(this);
}

/// A stat group, such as `{"type": "and", "filters": [...]}`.
@JsonSerializable(createFactory: false, explicitToJson: true)
class SearchStatGroupDto {
  /// Creates the DTO.
  const new({required this.filters, this.type = 'and'});

  /// How the filters combine; `and`.
  final String type;

  /// The stat filters.
  final List<SearchStatFilterDto> filters;

  /// The group JSON.
  Map<String, dynamic> toJson() => _$SearchStatGroupDtoToJson(this);
}

/// A stat filter, such as
/// `{"id": "explicit.stat_3299347043", "value": {"min": 50},
/// "disabled": false}`.
@JsonSerializable(
  createFactory: false,
  explicitToJson: true,
  includeIfNull: false,
)
class SearchStatFilterDto {
  /// Creates the DTO.
  const new({
    required this.id,
    this.value,
    this.disabled = false,
  });

  /// The trade stat id.
  final String id;

  /// The bounds, if any.
  final FilterValueDto? value;

  /// Whether the filter is switched off.
  final bool disabled;

  /// The filter JSON.
  Map<String, dynamic> toJson() => _$SearchStatFilterDtoToJson(this);
}

/// A filter group, such as `{"filters": {"rarity": {"option": "rare"}}}`.
@JsonSerializable(createFactory: false, explicitToJson: true)
class FilterGroupDto {
  /// Creates the DTO.
  const new(this.filters);

  /// The filters by id.
  final Map<String, FilterValueDto> filters;

  /// The group JSON.
  Map<String, dynamic> toJson() => _$FilterGroupDtoToJson(this);
}

/// A filter's value: an option, such as `{"option": "rare"}`, or bounds,
/// such as `{"min": 50}`.
@JsonSerializable(createFactory: false, includeIfNull: false)
class FilterValueDto {
  /// Creates the DTO.
  const new({this.option, this.min, this.max});

  /// The chosen option.
  final String? option;

  /// The lower bound.
  final num? min;

  /// The upper bound.
  final num? max;

  /// The value JSON.
  Map<String, dynamic> toJson() => _$FilterValueDtoToJson(this);
}

/// Response of a search: the query id, the matching listing ids (at most
/// 100), and how many listings match in total.
@JsonSerializable(createToJson: false)
class SearchResponseDto {
  /// Creates the DTO.
  const new({
    required this.id,
    required this.result,
    required this.total,
    this.complexity,
  });

  /// Parses the response JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$SearchResponseDtoFromJson(json);

  /// The query id, used to fetch listings.
  final String id;

  /// Listing ids, cheapest first.
  final List<String> result;

  /// The number of matching listings.
  final int total;

  /// The trade site's cost of the query.
  final int? complexity;
}
