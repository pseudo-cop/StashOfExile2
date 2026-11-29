import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:poe_core/src/features/trade_query/domain/entities/trade_search_query.dart';

part 'search_options.freezed.dart';

/// The user's choices that shape every search built for an item.
@freezed
abstract class SearchOptions with _$SearchOptions {
  /// Creates the options; the defaults are the builder's own.
  const factory({
    /// The share of each modifier roll used as the filter's lower bound.
    @Default(SearchOptions.defaultRollFraction) double rollFraction,

    /// Which listings the search includes.
    @Default(ListingStatus.securable) ListingStatus listingStatus,
  }) = _SearchOptions;

  /// The default [rollFraction].
  static const defaultRollFraction = 0.9;
}
