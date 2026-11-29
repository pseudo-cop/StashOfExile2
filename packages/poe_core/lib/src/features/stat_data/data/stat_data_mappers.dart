import 'package:poe_core/src/features/stat_data/data/dtos/trade_data_dtos.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';

/// The realm id of Path of Exile 2 leagues.
const poe2Realm = 'poe2';

/// Maps a stats response to [TradeStat]s, keeping the group as category.
List<TradeStat> mapStats(StatsResponseDto dto) => [
  for (final group in dto.result)
    for (final entry in group.entries)
      TradeStat(id: entry.id, text: entry.text, category: group.id),
];

/// Maps an items response to [TradeItemEntry]s.
List<TradeItemEntry> mapItems(ItemsResponseDto dto) => [
  for (final group in dto.result)
    for (final entry in group.entries)
      TradeItemEntry(
        category: group.id,
        type: entry.type,
        name: entry.name,
        isUnique: entry.flags?.unique ?? false,
        discriminator: entry.disc,
      ),
];

/// Maps a leagues response to the Path of Exile 2 [TradeLeague]s.
List<TradeLeague> mapLeagues(LeaguesResponseDto dto) => [
  for (final league in dto.result)
    if (league.realm == poe2Realm)
      TradeLeague(id: league.id, text: league.text),
];
