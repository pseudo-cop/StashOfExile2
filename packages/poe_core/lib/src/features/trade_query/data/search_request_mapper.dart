import 'package:poe_core/src/features/trade_query/data/dtos/search_dtos.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

/// Maps a [TradeSearchQuery] to the trade site's search request body.
SearchRequestDto toSearchRequestDto(TradeSearchQuery query) {
  final filters = <String, FilterGroupDto>{
    if (query.rarity case final rarity?)
      'type_filters': FilterGroupDto({
        'rarity': FilterValueDto(option: _rarityOption(rarity)),
      }),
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
