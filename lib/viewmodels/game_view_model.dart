import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:uuid/uuid.dart';

import '../core/game/lifelines.dart';
import '../core/game/scoring.dart';
import '../core/network/app_exception.dart';
import '../data/models/models.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/trivia_repository.dart';

/// Game states: setup happens on the previous screen, then
/// loading → playing ⇄ answered → finished (or error).
enum GamePhase { loading, playing, answered, finished, error }

/// Runs one game: questions, timer, scoring, lifelines and saving the match.
///
/// The view-model lives above the Question screen, so rotating the device
/// rebuilds the widgets without losing the game state or the timer.
class GameViewModel extends ChangeNotifier {
  GameViewModel({
    required this.settings,
    required PlayerProfile player,
    required TriviaRepository trivia,
    required MatchRepository matches,
    Future<void> Function()? onMatchSaved,
    Scoring scoring = const Scoring(),
    Random? random,
    Uuid? uuid,
    DateTime Function()? clock,
    this.autoTimer = true,
  }) : _player = player,
       _trivia = trivia,
       _matches = matches,
       _onMatchSaved = onMatchSaved,
       _scoring = scoring,
       _random = random,
       _uuid = uuid ?? const Uuid(),
       _clock = clock ?? DateTime.now {
    players = settings.playerNames.isEmpty
        ? [player.nickname]
        : settings.playerNames;
    _scores = List.filled(players.length, 0);
    _streaks = List.filled(players.length, 0);
  }

  final GameSettings settings;
  final PlayerProfile _player;
  final TriviaRepository _trivia;
  final MatchRepository _matches;
  final Future<void> Function()? _onMatchSaved;
  final Scoring _scoring;
  final Random? _random;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Tests turn this off and call [tick] themselves.
  final bool autoTimer;

  late final List<String> players;
  late List<int> _scores;
  late List<int> _streaks;

  GamePhase _phase = GamePhase.loading;
  List<TriviaQuestion> _questions = const [];
  final List<AnswerRecord> _answers = [];
  final Set<int> _usedFiftyFifty = {};
  final Set<int> _usedSkip = {};
  final Set<String> _hiddenAnswers = {};
  bool _fromCache = false;
  int _index = 0;
  late int _secondsLeft = _scoring.secondsPerQuestion;
  String? _selectedAnswer;
  String? _feedback;
  int _lastPoints = 0;
  String? _error;
  String? _matchId;
  Timer? _timer;
  DateTime? _questionShownAt;
  DateTime? _gameStartedAt;

  GamePhase get phase => _phase;
  List<TriviaQuestion> get questions => _questions;
  TriviaQuestion get question => _questions[_index];
  int get index => _index;
  int get secondsLeft => _secondsLeft;
  int get secondsPerQuestion => _scoring.secondsPerQuestion;
  String? get selectedAnswer => _selectedAnswer;
  String? get feedback => _feedback;
  int get lastPoints => _lastPoints;
  String? get error => _error;
  String? get matchId => _matchId;
  bool get fromCache => _fromCache;
  Set<String> get hiddenAnswers => Set.unmodifiable(_hiddenAnswers);
  int get currentPlayer => players.isEmpty ? 0 : _index % players.length;
  int scoreOf(int player) => _scores[player];
  int streakOf(int player) => _streaks[player];
  bool get canUseFiftyFifty =>
      _phase == GamePhase.playing && !_usedFiftyFifty.contains(currentPlayer);
  bool get canSkip =>
      _phase == GamePhase.playing && !_usedSkip.contains(currentPlayer);
  bool get isLastQuestion => _index + 1 >= _questions.length;

  Future<void> start() async {
    _phase = GamePhase.loading;
    _error = null;
    notifyListeners();
    try {
      final batch = await _trivia.questionsFor(settings);
      _questions = batch.questions;
      _fromCache = batch.fromCache;
      if (_questions.isEmpty) throw const NoResultsException();
      _gameStartedAt = _clock();
      _beginQuestion();
    } on AppException catch (error) {
      _error = error.message;
      _phase = GamePhase.error;
      notifyListeners();
    }
  }

  void _beginQuestion() {
    _phase = GamePhase.playing;
    _secondsLeft = _scoring.secondsPerQuestion;
    _selectedAnswer = null;
    _feedback = null;
    _lastPoints = 0;
    _hiddenAnswers.clear();
    _questionShownAt = _clock();
    _timer?.cancel();
    if (autoTimer) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
    notifyListeners();
  }

  /// One second passes.
  void tick() {
    if (_phase != GamePhase.playing) return;
    _secondsLeft--;
    if (_secondsLeft <= 0) {
      _secondsLeft = 0;
      _finishQuestion(null, timedOut: true);
    } else {
      notifyListeners();
    }
  }

  void answer(String answer) {
    if (_phase != GamePhase.playing) return;
    _finishQuestion(answer);
  }

  /// Answer by option index (0 = A). Used by buttons and, later, by voice.
  void answerAt(int optionIndex) {
    if (optionIndex < 0 || optionIndex >= question.answers.length) return;
    final option = question.answers[optionIndex];
    if (_hiddenAnswers.contains(option)) return;
    answer(option);
  }

  void useFiftyFifty() {
    if (!canUseFiftyFifty) return;
    _usedFiftyFifty.add(currentPlayer);
    _hiddenAnswers.addAll(
      fiftyFifty(question.answers, question.correctAnswer, random: _random),
    );
    notifyListeners();
  }

  void skip() {
    if (!canSkip) return;
    _usedSkip.add(currentPlayer);
    _finishQuestion(null);
  }

  void _finishQuestion(String? chosen, {bool timedOut = false}) {
    _timer?.cancel();
    final player = currentPlayer;
    final correct = chosen == question.correctAnswer;
    _streaks[player] = correct ? _streaks[player] + 1 : 0;
    _lastPoints = _scoring.pointsFor(
      correct: correct,
      secondsLeft: _secondsLeft,
      streak: _streaks[player],
    );
    _scores[player] += _lastPoints;
    _selectedAnswer = chosen;
    _feedback = correct
        ? 'Correct!'
        : timedOut
        ? 'Time’s up'
        : chosen == null
        ? 'Skipped'
        : 'Incorrect';

    final shownAt = _questionShownAt ?? _clock();
    _answers.add(
      AnswerRecord(
        position: _index,
        playerName: players[player],
        question: question.text,
        correctAnswer: question.correctAnswer,
        chosenAnswer: chosen,
        timeTakenMs: min(
          _clock().difference(shownAt).inMilliseconds,
          _scoring.secondsPerQuestion * 1000,
        ),
        points: _lastPoints,
      ),
    );
    _phase = GamePhase.answered;
    notifyListeners();
  }

  Future<void> next() async {
    if (_phase != GamePhase.answered) return;
    if (isLastQuestion) {
      await _finishGame();
    } else {
      _index++;
      _beginQuestion();
    }
  }

  Future<void> _finishGame() async {
    final finishedAt = _clock();
    final match = MatchRecord(
      id: _uuid.v4(),
      playerId: _player.id,
      mode: settings.mode,
      categoryId: settings.category.id,
      categoryName: settings.title ?? settings.category.name,
      difficulty: settings.difficulty.label,
      totalScore: _scores.first,
      correctCount: _answers.where((answer) => answer.isCorrect).length,
      questionCount: _answers.length,
      durationMs: finishedAt
          .difference(_gameStartedAt ?? finishedAt)
          .inMilliseconds,
      finishedAt: finishedAt,
      playerScores: {
        for (var i = 0; i < players.length; i++) players[i]: _scores[i],
      },
      challengeId: settings.challengeId,
      packId: settings.packId,
      answers: List.unmodifiable(_answers),
    );
    try {
      await _matches.save(match, _player);
      _matchId = match.id;
      _phase = GamePhase.finished;
      notifyListeners();
      await _onMatchSaved?.call();
    } catch (error) {
      _error = 'The result could not be saved: $error';
      _phase = GamePhase.error;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
