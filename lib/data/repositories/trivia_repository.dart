import '../../core/network/app_exception.dart';
import '../models/models.dart';
import '../sources/local/question_cache_dao.dart';
import '../sources/remote/trivia_remote_source.dart';

/// Questions for a game, with where they came from.
class QuestionBatch {
  const QuestionBatch(this.questions, {required this.fromCache});

  final List<TriviaQuestion> questions;

  /// True when the API could not be reached and cached questions are used.
  final bool fromCache;
}

/// Categories and questions: the API first, the SQLite cache when offline.
class TriviaRepository {
  TriviaRepository({
    required TriviaRemoteSource remote,
    required QuestionCacheDao cache,
  }) : _remote = remote,
       _cache = cache;

  final TriviaRemoteSource _remote;
  final QuestionCacheDao _cache;

  /// Errors that mean "the network is the problem", so the cache is used.
  static bool _isConnectionProblem(AppException error) =>
      error is OfflineException ||
      error is TimeoutAppException ||
      error is ServerException ||
      error is RateLimitException;

  Future<List<Category>> categories() async {
    try {
      final categories = await _remote.fetchCategories();
      await _cache.saveCategories(categories);
      return categories;
    } on AppException catch (error) {
      final cached = await _cache.categories();
      if (cached.isNotEmpty && _isConnectionProblem(error)) return cached;
      if (cached.isNotEmpty) return cached;
      rethrow;
    }
  }

  Future<QuestionBatch> questionsFor(GameSettings settings) async {
    final fixed = settings.fixedQuestions;
    if (fixed != null) return QuestionBatch(fixed, fromCache: false);

    try {
      final questions = await _remote.fetchQuestions(
        amount: settings.questionCount,
        categoryId: settings.category.id,
        difficulty: settings.difficulty.apiValue,
      );
      await _cache.saveQuestions(
        questions,
        requestedCategoryId: settings.category.id,
      );
      return QuestionBatch(questions, fromCache: false);
    } on AppException catch (error) {
      if (!_isConnectionProblem(error)) rethrow;
      final cached = await _cache.takeForOfflinePlay(
        categoryId: settings.category.id,
        difficulty: settings.difficulty.apiValue,
        count: settings.questionCount,
      );
      if (cached.isEmpty) throw const NoCachedQuestionsException();
      return QuestionBatch(cached, fromCache: true);
    }
  }

  /// Fetches questions online only (used to build a friend challenge).
  Future<List<TriviaQuestion>> onlineQuestions(GameSettings settings) {
    return _remote.fetchQuestions(
      amount: settings.questionCount,
      categoryId: settings.category.id,
      difficulty: settings.difficulty.apiValue,
    );
  }
}
