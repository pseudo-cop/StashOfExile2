import 'package:dio/dio.dart';
import 'package:poe_core/src/core/network/trade_api_exception.dart';
import 'package:poe_core/src/core/network/trade_rate_limited_exception.dart';
import 'package:poe_core/src/features/trade_query/data/dtos/search_dtos.dart';
import 'package:poe_core/src/features/trade_search/data/dtos/fetch_dtos.dart';

/// Sends searches and fetches listings on the trade site.
///
/// Uses a [Dio] made by `createTradeDio`, whose interceptor applies the
/// rate limits.
class TradeSearchRemoteDataSource {
  /// Creates the data source.
  const new(this._dio);

  final Dio _dio;

  /// The most listing ids one fetch request may carry.
  static const maxFetchIds = 10;

  /// `POST /api/trade2/search/poe2/{league}`.
  Future<SearchResponseDto> search(
    SearchRequestDto request, {
    required String league,
  }) => _call(
    'search',
    () => _dio.post<Map<String, dynamic>>(
      '/api/trade2/search/poe2/${Uri.encodeComponent(league)}',
      data: request.toJson(),
    ),
    SearchResponseDto.fromJson,
  );

  /// `GET /api/trade2/fetch/{ids}?query={queryId}` for at most
  /// [maxFetchIds] ids.
  Future<FetchResponseDto> fetch(List<String> ids, {required String queryId}) {
    if (ids.isEmpty || ids.length > maxFetchIds) {
      throw ArgumentError.value(ids.length, 'ids', '1 to $maxFetchIds ids');
    }
    return _call(
      'fetch',
      () => _dio.get<Map<String, dynamic>>(
        '/api/trade2/fetch/${ids.join(',')}',
        queryParameters: {'query': queryId},
      ),
      FetchResponseDto.fromJson,
    );
  }

  Future<T> _call<T>(
    String what,
    Future<Response<Map<String, dynamic>>> Function() request,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final Response<Map<String, dynamic>> response;
    try {
      response = await request();
    } on DioException catch (error) {
      if (error.error case final TradeRateLimitedException limited) {
        throw limited;
      }
      throw TradeApiException(
        'Trade $what failed: ${_reason(error)}',
        statusCode: error.response?.statusCode,
      );
    }
    final data = response.data;
    if (data == null) {
      throw TradeApiException(
        'Trade $what returned no JSON',
        statusCode: response.statusCode,
      );
    }
    try {
      return fromJson(data);
    } on Object catch (error) {
      // A changed response shape surfaces as a TypeError from fromJson.
      throw TradeApiException('Trade $what returned unexpected JSON: $error');
    }
  }

  /// The site's own error message when it sent one, such as
  /// `{"error": {"code": 2, "message": "Invalid query"}}`.
  static String _reason(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['error'] is Map) {
      final message = (data['error'] as Map)['message'];
      if (message is String) return message;
    }
    return error.message ?? error.type.name;
  }
}
