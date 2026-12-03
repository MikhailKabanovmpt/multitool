import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}


class ApiService {
  
  static const String _apiKey = 'DecrIctvIF8qN7rG99EbJDfErQedfX7DCC9KKP7B';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.api-ninjas.com/v1/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'X-Api-Key': _apiKey},
    ),
  );

  Future<dynamic> _get(String path, {Map<String, dynamic>? params}) async {
    try {
      final r = await _dio.get(path, queryParameters: params);
      return r.data;
    } on DioException catch (e) {
      throw _convert(e);
    }
  }

  
  Future<double> getExchangeRate(String pair) async {
    final data = await _get('exchangerate', params: {'pair': pair});
    final v = (data is Map) ? data['exchange_rate'] : null;
    final rate = double.tryParse(v.toString());
    if (rate == null) throw ApiException('Нет данных по паре $pair.');
    return rate;
  }

  
  Future<double> getCryptoPrice(String symbol) async {
    final data = await _get('cryptoprice', params: {'symbol': symbol});
    final v = (data is Map) ? data['price'] : null;
    final price = double.tryParse(v.toString());
    if (price == null) throw ApiException('Нет данных по $symbol.');
    return price;
  }

 
  Future<String> generatePassword({
    required int length,
    bool excludeNumbers = false,
    bool excludeSpecial = false,
    bool excludeUppercase = false,
  }) async {
    final params = <String, dynamic>{'length': length};
    if (excludeNumbers) params['exclude_numbers'] = 'true';
    if (excludeSpecial) params['exclude_special_chars'] = 'true';
    if (excludeUppercase) params['exclude_uppercase'] = 'true';
    final data = await _get('passwordgenerator', params: params);
    final p = (data is Map) ? data['random_password'] : null;
    if (p == null) throw ApiException('Не удалось сгенерировать пароль.');
    return p.toString();
  }

  
  Future<({String text, String author})> getQuote() async {
    final data = await _get('quotes');
    if (data is List && data.isNotEmpty) {
      return (
        text: data.first['quote'].toString(),
        author: data.first['author'].toString(),
      );
    }
    throw ApiException('Цитат пока нет.');
  }

  
  Future<String> getFact() async {
    final data = await _get('facts');
    if (data is List && data.isNotEmpty) return data.first['fact'].toString();
    throw ApiException('Фактов пока нет.');
  }

 
  Future<String> getJoke() async {
    final data = await _get('dadjokes');
    if (data is List && data.isNotEmpty) return data.first['joke'].toString();
    throw ApiException('Шуток пока нет.');
  }

  ApiException _convert(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return ApiException('Превышено время ожидания. Попробуйте позже.');
      case DioExceptionType.connectionError:
        return ApiException('Нет подключения к интернету.');
      case DioExceptionType.cancel:
        return ApiException('Запрос отменён.');
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        final body = e.response?.data;
        final apiMsg = (body is Map && body['error'] != null)
            ? body['error'].toString()
            : null;
        if (code == 401 || code == 403) {
          return ApiException('Ошибка $code: проверьте API-ключ.');
        }
        if (code == 429) {
          return ApiException('Слишком много запросов, подождите немного.');
        }
        return ApiException(apiMsg ?? 'Ошибка сервера: $code');
      default:
        return ApiException('Неизвестная ошибка: ${e.message}');
    }
  }
}
