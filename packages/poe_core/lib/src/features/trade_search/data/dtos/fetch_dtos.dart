import 'package:json_annotation/json_annotation.dart';

part 'fetch_dtos.g.dart';

/// Response of `GET /api/trade2/fetch/{ids}?query={queryId}`.
@JsonSerializable(createToJson: false)
class FetchResponseDto {
  /// Creates the DTO.
  const new({required this.result});

  /// Parses the response JSON.
  factory fromJson(Map<String, dynamic> json) =>
      _$FetchResponseDtoFromJson(json);

  /// The listings, in the requested order. Entries can be null when a
  /// listing is gone; they are skipped.
  final List<FetchResultDto?> result;
}

/// One fetched listing: its id, listing details and item.
@JsonSerializable(createToJson: false)
class FetchResultDto {
  /// Creates the DTO.
  const new({required this.id, required this.listing});

  /// Parses the result JSON.
  factory fromJson(Map<String, dynamic> json) => _$FetchResultDtoFromJson(json);

  /// The listing id.
  final String id;

  /// The listing details.
  final ListingDto listing;
}

/// The `listing` object: when it was indexed, its price, and the seller.
/// Seller names and stash details are not read.
@JsonSerializable(createToJson: false)
class ListingDto {
  /// Creates the DTO.
  const new({this.indexed, this.price, this.account});

  /// Parses the listing JSON.
  factory fromJson(Map<String, dynamic> json) => _$ListingDtoFromJson(json);

  /// When the listing was indexed, as an ISO 8601 string.
  final String? indexed;

  /// The price; null for unpriced listings.
  final PriceDto? price;

  /// The seller's online state.
  final AccountDto? account;
}

/// A listing's price, such as
/// `{"type": "~b/o", "amount": 3, "currency": "transmute"}`.
@JsonSerializable(createToJson: false)
class PriceDto {
  /// Creates the DTO.
  const new({required this.amount, required this.currency, this.type});

  /// Parses the price JSON.
  factory fromJson(Map<String, dynamic> json) => _$PriceDtoFromJson(json);

  /// The amount.
  final num amount;

  /// The currency id.
  final String currency;

  /// The note type, such as `~b/o`.
  final String? type;
}

/// The seller part of a listing. Only whether they are online is read.
@JsonSerializable(createToJson: false)
class AccountDto {
  /// Creates the DTO.
  const new({this.online});

  /// Parses the account JSON.
  factory fromJson(Map<String, dynamic> json) => _$AccountDtoFromJson(json);

  /// Non-null when the seller is online.
  final Object? online;
}
