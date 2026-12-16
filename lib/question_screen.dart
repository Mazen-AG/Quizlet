import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'game_engine.dart';
import 'game_settings.dart';
import 'match_result.dart';
import 'player_store.dart';
import 'profile_view_model.dart';
import 'results_screen.dart';
import 'sample_questions.dart';
import 'trivia_api.dart';
import 'trivia_question.dart';
import 'trivia_repository.dart';
import 'voice_command_button.dart';
import 'voice_commands.dart';
import 'voice_service.dart';

class QuestionScreen extends StatefulWidget {
  const QuestionScreen({
    super.key,
    required this.settings,
    this.loadQuestions,
    this.challengeId,
    this.dailyOwnerUid,
    this.dailyDate,
    this.onSaved,
  }) : assert(challengeId == null || loadQuestions != null),
       assert((dailyOwnerUid == null) == (dailyDate == null));

  final GameSettings settings;
  final Future<List<TriviaQuestion>> Function(GameSettings)? loadQuestions;
  final String? challengeId;
  final String? dailyOwnerUid;
  final DateTime? dailyDate;
  final VoidCallback? onSaved;

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  static const _questionSeconds = 20;

  final _scroll = ScrollController();
  final _trivia = TriviaRepository();
  final _usedFiftyFifty = <int>{};
  final _usedSkip = <int>{};
  final _hiddenAnswers = <String>{};
  final _answers = <MatchAnswer>[];
  late final _players = widget.settings.playerNames.isEmpty
      ? ['You']
      : widget.settings.playerNames;
  late final _scores = List.filled(_players.length, 0);
  late final _streaks = StreakTracker(_players.length);
  final _game = GameStateMachine();

  var _questions = <TriviaQuestion>[];
  Timer? _timer;
  String? _error;
  String? _selectedAnswer;
  String? _feedback;
  int _index = 0;
  int _secondsLeft = _questionSeconds;
  bool _usingSamples = false;
  bool _offline = false;
  late final LocalPlayer _owner;

  int get _player => _index % _players.length;
  TriviaQuestion get _question => _questions[_index];
  bool get _isPack =>
      widget.loadQuestions != null && widget.challengeId == null;

  @override
  void initState() {
    super.initState();
    _owner = context.read<ProfileViewModel>().player!;
    _loadQuestions();
  }

  @override
  void dispose() {
    final voice = VoiceService.instance;
    unawaited(voice.stopSpeaking());
    if (voice.isListening) {
      // Stop after this frame so the app bar is not rebuilt while closing.
      scheduleMicrotask(() => unawaited(voice.stopListening()));
    }
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    try {
      final load = widget.loadQuestions;
      final round = load == null
          ? await _trivia.loadRound(widget.settings)
          : (questions: await load(widget.settings), offline: false);
      if (!mounted) return;
      if (round.questions.isEmpty) {
        throw const TriviaException('No questions could be loaded.');
      }
      setState(() {
        _questions = round.questions;
        _offline = round.offline;
        _game.start();
      });
      _startTimer();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = _isPack
            ? 'Could not open this question pack.'
            : widget.challengeId != null
            ? 'Could not load this challenge. Try again online.'
            : error is TriviaException
            ? error.message
            : 'Could not load questions. Check your connection and try again.';
      });
    }
  }

  void _playSamples() {
    if (_error == null) return;
    setState(() {
      _error = null;
      _usingSamples = true;
      _offline = false;
      _questions = sampleQuestions;
      _game.start();
    });
    _startTimer();
  }

  void _startTimer() {
    _readQuestionIfEnabled();
    // Only count a question when it is shown, in case the player leaves early.
    if (_offline) {
      _trivia.markShown(_question).catchError((Object error) {
        debugPrint('Could not update offline progress: $error');
      });
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timer.tick >= _questionSeconds) {
        setState(() => _secondsLeft = 0);
        _finishQuestion();
      } else {
        setState(() => _secondsLeft = _questionSeconds - timer.tick);
      }
    });
  }

  void _finishQuestion([String? answer]) {
    if (_feedback != null) return;
    _timer?.cancel();
    unawaited(VoiceService.instance.stopSpeaking());
    final correct = answer == _question.correctAnswer;
    final outcome = switch ((correct, answer, _secondsLeft)) {
      (true, _, _) => AnswerOutcome.correct,
      (_, _, 0) => AnswerOutcome.timedOut,
      (_, null, _) => AnswerOutcome.skipped,
      _ => AnswerOutcome.incorrect,
    };
    final streak = _streaks.record(_player, correct);
    setState(() {
      _selectedAnswer = answer;
      _scores[_player] += Scoring.pointsFor(
        correct: correct,
        secondsLeft: _secondsLeft,
        streak: streak,
      );
      _feedback = outcome.label;
      _answers.add(
        MatchAnswer(
          playerIndex: _player,
          question: _question.text,
          selectedAnswer: answer,
          correctAnswer: _question.correctAnswer,
          outcome: outcome,
          seconds: _questionSeconds - _secondsLeft,
        ),
      );
    });
  }

  void _useFiftyFifty() {
    setState(() {
      _usedFiftyFifty.add(_player);
      _hiddenAnswers.addAll(fiftyFiftyHidden(_question));
    });
  }

  void _skipQuestion() {
    _usedSkip.add(_player);
    _finishQuestion();
  }

  void _nextQuestion() {
    if (_feedback == null || _game.isFinished) return;
    if (_index + 1 == _questions.length) {
      _game.finish();
      final result = MatchResult(
        playedAt: DateTime.now(),
        category: _usingSamples ? 'Mixed trivia' : widget.settings.category,
        difficulty: _usingSamples
            ? 'Mixed difficulty'
            : widget.settings.difficulty,
        isSample: _usingSamples,
        players: [
          for (var index = 0; index < _players.length; index++)
            MatchPlayer(name: _players[index], score: _scores[index]),
        ],
        answers: _answers,
      );
      Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute<void>(
          builder: (_) => ResultsScreen(
            result: result,
            owner: _owner,
            isPack: _isPack,
            challengeId: widget.challengeId,
            dailyOwnerUid: widget.dailyOwnerUid,
            dailyDate: widget.dailyDate,
            onSaved: widget.onSaved,
          ),
        ),
      );
      return;
    }
    setState(() {
      _index++;
      _secondsLeft = _questionSeconds;
      _selectedAnswer = null;
      _feedback = null;
      _hiddenAnswers.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _startTimer();
  }

  void _readQuestion() {
    if (_questions.isEmpty) return;
    unawaited(
      VoiceService.instance.speak(
        questionScript(_question, number: _index + 1, hidden: _hiddenAnswers),
      ),
    );
  }

  void _readQuestionIfEnabled() {
    if (VoiceService.instance.readAloud) _readQuestion();
  }

  /// Answers the question with what the player said, such as "B",
  /// "option B" or the answer text. Returns false if it was not an answer.
  bool _answerByVoice(String heard) {
    if (_questions.isEmpty || _feedback != null) return false;
    final index = parseVoiceAnswer(heard, _question.answers);
    if (index == null) return false;
    final answer = _question.answers[index];
    if (_hiddenAnswers.contains(answer)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Option ${answerLetter(index)} was removed by 50/50.'),
        ),
      );
      return true;
    }
    _finishQuestion(answer);
    return true;
  }

  void _voiceCommand(String action) {
    if (_questions.isEmpty) return;
    final answered = _feedback != null;
    switch (action) {
      case 'fiftyFifty' when !answered && !_usedFiftyFifty.contains(_player):
        _useFiftyFifty();
      case 'skip' when !answered && !_usedSkip.contains(_player):
        _skipQuestion();
      case 'next' when answered:
        _nextQuestion();
      case 'repeat':
        _readQuestion();
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That can’t be done right now.')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Question'),
        actions: [
          ReadAloudButton(onEnabled: _readQuestion),
          VoiceCommandButton(
            tooltip: 'Answer by voice',
            onHeard: _answerByVoice,
            commands: const {
              'fiftyFifty': ['fifty fifty', '50 50', 'half'],
              'skip': ['skip'],
              'next': ['next', 'next question', 'continue', 'finish'],
              'repeat': ['repeat', 'read', 'again'],
            },
            onCommand: _voiceCommand,
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >= 600 ||
                MediaQuery.orientationOf(context) == Orientation.landscape;
            return SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      if (error != null) ...[
                        Text(error),
                        FilledButton(
                          onPressed: () {
                            if (_error == null) return;
                            setState(() => _error = null);
                            _loadQuestions();
                          },
                          child: const Text('Try again'),
                        ),
                        if (widget.loadQuestions == null)
                          OutlinedButton(
                            onPressed: _playSamples,
                            child: const Text('Play a 5-question sample round'),
                          ),
                      ] else if (_questions.isEmpty) ...[
                        const Center(child: CircularProgressIndicator()),
                        const Text(
                          'Loading questions…',
                          textAlign: TextAlign.center,
                        ),
                      ] else
                        ..._buildQuestion(theme, wide),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildQuestion(ThemeData theme, bool wide) {
    final colors = theme.colorScheme;
    final answered = _feedback != null;
    final options = [
      for (var index = 0; index < _question.answers.length; index++)
        if (!_hiddenAnswers.contains(_question.answers[index]))
          _buildAnswer(theme, index),
    ];

    return [
      Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          Text('Question ${_index + 1} of ${_questions.length}'),
          if (_players.length > 1) Text('${_players[_player]}’s turn'),
          Text('Score ${_scores[_player]}'),
          if (_streaks.current(_player) > 1)
            Text('Streak ${_streaks.current(_player)}'),
          Text('${_secondsLeft}s left'),
        ],
      ),
      LinearProgressIndicator(
        value: _secondsLeft / _questionSeconds,
        semanticsLabel: 'Time left',
        semanticsValue: '$_secondsLeft seconds',
      ),
      Card(
        margin: EdgeInsets.zero,
        color: colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _question.text,
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
      if (wide)
        for (var index = 0; index < options.length; index += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(child: options[index]),
              Expanded(
                child: index + 1 < options.length
                    ? options[index + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          )
      else
        ...options,
      if (answered) ...[
        Text(
          '$_feedback · Correct answer: ${_question.correctAnswer}',
          style: theme.textTheme.bodyLarge,
          semanticsLabel:
              '$_feedback. Correct answer: ${_question.correctAnswer}',
        ),
        FilledButton(
          onPressed: _nextQuestion,
          child: Text(
            _index + 1 == _questions.length ? 'Finish round' : 'Next question',
          ),
        ),
      ] else
        Wrap(
          spacing: 12,
          children: [
            OutlinedButton(
              onPressed: _usedFiftyFifty.contains(_player)
                  ? null
                  : _useFiftyFifty,
              child: const Text('50/50'),
            ),
            OutlinedButton(
              onPressed: _usedSkip.contains(_player) ? null : _skipQuestion,
              child: const Text('Skip'),
            ),
          ],
        ),
      Text(
        _usingSamples
            ? 'Sample round'
            : _isPack
            ? 'Custom question pack'
            : widget.challengeId != null
            ? 'Friend challenge'
            : _offline
            ? 'Offline · Saved questions from Open Trivia Database'
            : 'Questions from Open Trivia Database',
        style: theme.textTheme.bodySmall,
      ),
    ];
  }

  Widget _buildAnswer(ThemeData theme, int index) {
    final answer = _question.answers[index];
    final answered = _feedback != null;
    final correct = answered && answer == _question.correctAnswer;
    final wrong = answered && answer == _selectedAnswer && !correct;
    final colors = theme.colorScheme;

    return OutlinedButton(
      onPressed: answered ? null : () => _finishQuestion(answer),
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        disabledForegroundColor: correct
            ? colors.onSecondaryContainer
            : wrong
            ? colors.onErrorContainer
            : colors.onSurface,
        disabledBackgroundColor: correct
            ? colors.secondaryContainer
            : wrong
            ? colors.errorContainer
            : null,
      ),
      child: Text('${String.fromCharCode(65 + index)}. $answer'),
    );
  }
}
