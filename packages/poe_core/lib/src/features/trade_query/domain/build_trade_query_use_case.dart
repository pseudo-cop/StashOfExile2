import 'package:poe_core/src/features/item_parser/domain/entities/parsed_item.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';
import 'package:poe_core/src/features/trade_query/domain/base_type_resolver.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/search_options.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';
import 'package:poe_core/src/features/trade_query/domain/stat_matcher.dart';
import 'package:poe_core/src/features/trade_query/domain/trade_query_builder.dart';

/// Builds the trade search for a parsed item: resolves its base type,
/// matches its modifier lines to trade stats, and applies the builder's
/// defaults and the user's [SearchOptions].
class BuildTradeQuery {
  /// Creates the use case over the trade reference data.
  ///
  /// Building the matcher indexes every stat, so create this once per
  /// [StatData] and reuse it.
  new(StatData data)
    : _resolver = BaseTypeResolver(data.items),
      _matcher = StatMatcher(data.stats),
      _statIds = {for (final stat in data.stats) stat.id};

  final BaseTypeResolver _resolver;
  final StatMatcher _matcher;
  final Set<String> _statIds;

  /// Builds the search for [item] with [options].
  BuiltTradeQuery call(
    ParsedItem item, {
    SearchOptions options = const SearchOptions(),
  }) {
    final baseType = _resolver.resolve(item);
    final built = TradeQueryBuilder(rollFraction: options.rollFraction).build(
      item,
      baseType: baseType,
      matches: _matcher.match(item, baseType: baseType),
      statIds: _statIds,
    );
    return built.copyWith(
      query: built.query.copyWith(status: options.listingStatus),
    );
  }
}
