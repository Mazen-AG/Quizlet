import 'package:dio/dio.dart';

import '../../models/game_settings.dart';
import 'trivia_client.dart';
import '../../models/trivia_question.dart';

export 'trivia_client.dart' show TriviaException;

class TriviaApi {
  TriviaApi({Dio? dio}) : _dio = dio ?? createTriviaClient();

  static final shared = TriviaApi();
  final Dio _dio;
  static const _categoryIds = {
    'General Knowledge': 9,
    'Science': 17,
    'Geography': 22,
    'History': 23,
  };
  static final basicCategories = Map<int, String>.unmodifiable({
    for (final category in _categoryIds.entries) category.value: category.key,
  });

  Future<Map<int, String>>? _categories;

  Future<Map<int, String>> fetchCategories() {
    return _categories ??= _loadCategories();
  }

  Future<Map<int, String>> _loadCategories() async {
    try {
      final data = await _get('/api_category.php');
      final entries = data['trivia_categories'];
      final categories = <int, String>{};
      if (entries is List) {
        for (final entry in entries) {
          if (entry case {
            'id': final int id,
            'name': final String name,
          } when id > 0 && name.isNotEmpty) {
            categories[id] = name;
          }
        }
      }
      if (categories.isEmpty) {
        throw const TriviaException(
          'The trivia service returned no categories.',
        );
      }
      return Map.unmodifiable(categories);
    } catch (_) {
      _categories = null;
      rethrow;
    }
  }

  Future<List<TriviaQuestion>> fetchQuestions(GameSettings settings) async {
    final category = settings.categoryId ?? _categoryIds[settings.category];
    final data = await _get('/api.php', {
      'amount': settings.questionCount,
      if (category != null) 'category': category,
      if (settings.difficulty != 'Any difficulty')
        'difficulty': settings.difficulty.toLowerCase(),
      'type': 'multiple',
      'encode': 'url3986',
    });
    final results = data['results'];
    if (results is! List || results.isEmpty) {
      throw const TriviaException('No questions could be loaded.');
    }
    return [
      for (final result in results)
        TriviaQuestion.fromJson(result as Map<String, dynamic>),
    ];
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, dynamic>? query,
  ]) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      final data = response.data;
      final error = TriviaException.forResponseCode(data?['response_code']);
      if (error != null) throw error;
      if (data == null) {
        throw const TriviaException('The trivia service returned no data.');
      }
      return data;
    } on DioException catch (error) {
      throw TriviaException.fromDio(error);
    }
  }
}
