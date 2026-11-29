import 'package:dio/dio.dart';
import 'package:poe_core/src/core/network/trade_api_exception.dart';
import 'package:poe_core/src/features/stat_data/data/dtos/trade_data_dtos.dart';

/// Downloads the trade site's reference data from `/api/trade2/data/*`.
class StatDataRemoteDataSource {
  /// Creates the data source on a [Dio] made by `createTradeDio`.
  const new(this._dio);

  final Dio _dio;

  /// `GET /api/trade2/data/stats`.
  Future<StatsResponseDto> fetchStats() =>
      _get('stats', StatsResponseDto.fromJson);

  /// `GET /api/trade2/data/items`.
  Future<ItemsResponseDto> fetchItems() =>
      _get('items', ItemsResponseDto.fromJson);

  /// `GET /api/trade2/data/leagues`.
  Future<LeaguesResponseDto> fetchLeagues() =>
      _get('leagues', LeaguesResponseDto.fromJson);

  Future<T> _get<T>(
    String endpoint,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final path = '/api/trade2/data/$endpoint';
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.get<Map<String, dynamic>>(path);
    } on DioException catch (error) {
      throw TradeApiException(
        'GET $path failed: ${error.message ?? error.type.name}',
        statusCode: error.response?.statusCode,
      );
    }
    final data = response.data;
    if (data == null) {
      throw TradeApiException(
        'GET $path returned no JSON',
        statusCode: response.statusCode,
      );
    }
    try {
      return fromJson(data);
    } on Object catch (error) {
      // A changed response shape surfaces as a TypeError from the generated
      // fromJson; report it as an API error instead of crashing.
      throw TradeApiException('GET $path returned unexpected JSON: $error');
    }
  }
}
