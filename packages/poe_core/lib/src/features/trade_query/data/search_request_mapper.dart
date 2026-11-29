import 'package:poe_core/src/features/trade_query/data/dtos/search_dtos.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

/// Maps a [TradeSearchQuery] to the trade site's search request body.
SearchRequestDto toSearchRequestDto(TradeSearchQuery query) {
  final typeFilters = <String, FilterValueDto>{
    if (query.rarity case final rarity?)
      'rarity': FilterValueDto(option: _rarityOption(rarity)),
    'quality': ?_range(query.quality),
    'ilvl': ?_range(query.itemLevel),
  };
  final filters = <String, FilterGroupDto>{
    if (typeFilters.isNotEmpty) 'type_filters': FilterGroupDto(typeFilters),
    if (_range(query.runeSockets) case final sockets?)
      'equipment_filters': FilterGroupDto({'rune_sockets': sockets}),
    if (query.corrupted case final corrupted?)
      'misc_filters': FilterGroupDto({
        'corrupted': FilterValueDto(option: '$corrupted'),
      }),
  };
  return SearchRequestDto(
    query: SearchQueryDto(
      status: FilterValueDto(option: _statusOption(query.status)),
      name: query.name,
      type: query.type,
      stats: [
        SearchStatGroupDto(
          filters: [
            for (final filter in query.stats)
              SearchStatFilterDto(
                id: filter.id,
                value: filter.min == null && filter.max == null
                    ? null
                    : FilterValueDto(
                        min: _number(filter.min),
                        max: _number(filter.max),
                      ),
                disabled: filter.disabled,
              ),
          ],
        ),
      ],
      filters: filters,
    ),
  );
}

/// The bounds of [filter], or null when it is unset, switched off or has no
/// bound: the trade site then applies no filter.
FilterValueDto? _range(RangeFilter? filter) => switch (filter) {
  RangeFilter(disabled: false, :final min, :final max)
      when min != null || max != null =>
    FilterValueDto(min: min, max: max),
  _ => null,
};

String _statusOption(ListingStatus status) => switch (status) {
  .securable => 'securable',
  .online => 'online',
  .onlineLeague => 'onlineleague',
  .available => 'available',
  .any => 'any',
};

String _rarityOption(RarityFilter rarity) => switch (rarity) {
  .normal => 'normal',
  .magic => 'magic',
  .rare => 'rare',
  .unique => 'unique',
  .nonUnique => 'nonunique',
};

/// Whole numbers as ints (`50`, not `50.0`), as the trade site writes them.
num? _number(double? value) => value == null
    ? null
    : value == value.truncateToDouble()
    ? value.toInt()
    : value;
