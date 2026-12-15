import 'package:flutter/foundation.dart' hide Category;

import '../core/network/app_exception.dart';
import '../data/models/models.dart';
import '../data/repositories/trivia_repository.dart';

/// Loads the category list for the Game Setup screen and keeps the choices,
/// so they survive rotation.
class GameSetupViewModel extends ChangeNotifier {
  GameSetupViewModel(this._trivia, {bool passAndPlay = false})
    : _passAndPlay = passAndPlay;

  final TriviaRepository _trivia;

  List<Category> _categories = const [Category.any];
  bool _loadingCategories = false;
  String? _categoryError;

  Category _category = Category.any;
  Difficulty _difficulty = Difficulty.any;
  int _questionCount = 10;
  bool _passAndPlay;
  int _playerCount = 2;

  List<Category> get categories => _categories;
  bool get loadingCategories => _loadingCategories;
  String? get categoryError => _categoryError;
  Category get category => _category;
  Difficulty get difficulty => _difficulty;
  int get questionCount => _questionCount;
  bool get passAndPlay => _passAndPlay;
  int get playerCount => _playerCount;

  static const questionCounts = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50];

  Future<void> loadCategories() async {
    _loadingCategories = true;
    _categoryError = null;
    notifyListeners();
    try {
      final loaded = await _trivia.categories();
      _categories = [Category.any, ...loaded];
    } on AppException catch (error) {
      _categoryError = error.message;
    } finally {
      _loadingCategories = false;
      notifyListeners();
    }
  }

  set category(Category value) {
    _category = value;
    notifyListeners();
  }

  set difficulty(Difficulty value) {
    _difficulty = value;
    notifyListeners();
  }

  set questionCount(int value) {
    _questionCount = value;
    notifyListeners();
  }

  set passAndPlay(bool value) {
    _passAndPlay = value;
    notifyListeners();
  }

  set playerCount(int value) {
    _playerCount = value;
    notifyListeners();
  }

  GameSettings buildSettings(List<String> names) => GameSettings(
    mode: _passAndPlay ? GameMode.passAndPlay : GameMode.solo,
    category: _category,
    difficulty: _difficulty,
    questionCount: _questionCount,
    playerNames: _passAndPlay
        ? List.unmodifiable(names.take(_playerCount).map((n) => n.trim()))
        : const [],
  );
}
