import 'package:poe_core/src/features/item_parser/domain/item_parse_exception.dart';
import 'package:poe_core/src/features/item_parser/domain/parse_item_text_use_case.dart';
import 'package:poe_core/src/features/price_check/domain/entities/price_check.dart';
import 'package:poe_core/src/features/stat_data/domain/entities/stat_data.dart';
import 'package:poe_core/src/features/stat_data/domain/load_stat_data_use_case.dart';
import 'package:poe_core/src/features/stat_data/domain/stat_data_unavailable_exception.dart';
import 'package:poe_core/src/features/trade_query/domain/build_trade_query_use_case.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/search_options.dart';

/// Turns a captured item text into a [PreparedPriceCheck]: parses it and
/// builds its trade search.
///
/// The trade reference data is loaded once and kept in memory, together with
/// the stat matcher built from it; it is loaded again once it is older than
/// [maxAge], so a long-running app picks up the daily refresh.
class PreparePriceCheck {
  /// Creates the use case. [_now] is injectable for tests.
  new({
    required this._loadStatData,
    this._parseItemText = const ParseItemText(),
    this.maxAge = const Duration(hours: 24),
    this._now = DateTime.now,
  });

  /// How long the loaded reference data is kept before loading it again.
  final Duration maxAge;

  final LoadStatData _loadStatData;
  final ParseItemText _parseItemText;
  final DateTime Function() _now;
  StatData? _data;
  BuildTradeQuery? _buildTradeQuery;

  /// Parses [itemText] and builds its search with [options].
  ///
  /// Throws an [ItemParseException] when the text is not an item, and a
  /// [StatDataUnavailableException] when there is no trade reference data.
  Future<PreparedPriceCheck> call(
    String itemText, {
    SearchOptions options = const SearchOptions(),
  }) async {
    final item = _parseItemText(itemText);
    final build = await _builder();
    return PreparedPriceCheck(
      item: item,
      built: build(item, options: options),
    );
  }

  Future<BuildTradeQuery> _builder() async {
    final data = _data;
    final build = _buildTradeQuery;
    if (data != null &&
        build != null &&
        _now().difference(data.fetchedAt) < maxAge) {
      return build;
    }
    final fresh = await _loadStatData();
    _data = fresh;
    return _buildTradeQuery = BuildTradeQuery(fresh);
  }
}
