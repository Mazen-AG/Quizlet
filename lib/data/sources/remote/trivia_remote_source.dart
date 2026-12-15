import 'package:dio/dio.dart';

import '../../../core/network/app_exception.dart';
import '../../../core/network/interceptors/error_mapping_interceptor.dart';
import '../../models/models.dart';

/// Calls Open Trivia DB through the configured [Dio] client.
///
/// Endpoints used (all HTTP GET, JSON responses):
/// * `/api_category.php`  – list of categories
/// * `/api.php`           – questions (`amount`, `category`, `difficulty`,
///                          `type`, `encode`, `token`)
/// * `/api_token.php`     – session tokens (used by the token interceptor)
class TriviaRemoteSource {
  TriviaRemoteSource(this._dio);

  final Dio _dio;

  Future<List<Category>> fetchCategories() {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api_category.php',
      );
      final list = response.data?['trivia_categories'];
      if (list is! List) throw const ServerException();
      return [
        for (final item in list)
          Category.fromApiJson(Map<String, dynamic>.from(item as Map)),
      ];
    });
  }

  Future<List<TriviaQuestion>> fetchQuestions({
    required int amount,
    int categoryId = 0,
    String? difficulty,
  }) {
    return _guard(() async {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api.php',
        queryParameters: {
          'amount': amount,
          if (categoryId != 0) 'category': categoryId,
          'difficulty': ?difficulty,
          'type': 'multiple',
          // Text is requested percent-encoded and decoded by the model.
          'encode': 'url3986',
        },
      );
      final results = response.data?['results'];
      if (results is! List || results.isEmpty) {
        throw const NoResultsException();
      }
      return [
        for (final item in results)
          TriviaQuestion.fromApiJson(Map<String, dynamic>.from(item as Map)),
      ];
    });
  }

  /// Unwraps the [AppException] the interceptors put inside a DioException.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw ErrorMappingInterceptor.fromDioException(error);
    }
  }
}
