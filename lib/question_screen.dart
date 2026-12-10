import 'dart:async';

import 'package:flutter/material.dart';

import 'game_settings.dart';
import 'results_screen.dart';
import 'sample_questions.dart';
import 'trivia_api.dart';
import 'trivia_question.dart';

class QuestionScreen extends StatefulWidget {
  const QuestionScreen({super.key, required this.settings, this.loadQuestions});

  final GameSettings settings;
  final Future<List<TriviaQuestion>> Function(GameSettings)? loadQuestions;

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  static const _questionSeconds = 20;

  final _scroll = ScrollController();
  final _usedFiftyFifty = <int>{};
  final _usedSkip = <int>{};
  final _hiddenAnswers = <String>{};
  late final _players = widget.settings.playerNames.isEmpty
      ? ['You']
      : widget.settings.playerNames;
  late final _scores = List.filled(_players.length, 0);

  var _questions = <TriviaQuestion>[];
  Timer? _timer;
  String? _error;
  String? _selectedAnswer;
  String? _feedback;
  int _index = 0;
  int _secondsLeft = _questionSeconds;
  bool _usingSamples = false;

  int get _player => _index % _players.length;
  TriviaQuestion get _question => _questions[_index];

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    try {
      final load = widget.loadQuestions ?? TriviaApi.shared.fetchQuestions;
      final questions = await load(widget.settings);
      if (!mounted) return;
      if (questions.isEmpty) {
        throw const TriviaException('No questions could be loaded.');
      }
      setState(() => _questions = questions);
      _startTimer();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is TriviaException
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
      _questions = sampleQuestions;
    });
    _startTimer();
  }

  void _startTimer() {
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
    final correct = answer == _question.correctAnswer;
    setState(() {
      _selectedAnswer = answer;
      if (correct) _scores[_player] += 10 + _secondsLeft;
      _feedback = switch ((correct, answer, _secondsLeft)) {
        (true, _, _) => 'Correct!',
        (_, _, 0) => 'Time’s up',
        (_, null, _) => 'Skipped',
        _ => 'Incorrect',
      };
    });
  }

  void _useFiftyFifty() {
    final wrongAnswers =
        _question.answers
            .where((answer) => answer != _question.correctAnswer)
            .toList()
          ..shuffle();
    setState(() {
      _usedFiftyFifty.add(_player);
      _hiddenAnswers.addAll(wrongAnswers.take(2));
    });
  }

  void _skipQuestion() {
    _usedSkip.add(_player);
    _finishQuestion();
  }

  void _nextQuestion() {
    if (_feedback == null) return;
    setState(() {
      _index++;
      _secondsLeft = _questionSeconds;
      _selectedAnswer = null;
      _feedback = null;
      _hiddenAnswers.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (_index < _questions.length) _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final error = _error;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Question'),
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
                      ] else if (_index == _questions.length)
                        ..._buildRoundSummary(theme)
                      else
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
        _usingSamples ? 'Sample round' : 'Questions from Open Trivia Database',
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

  List<Widget> _buildRoundSummary(ThemeData theme) {
    return [
      Text('Round complete', style: theme.textTheme.headlineSmall),
      for (var index = 0; index < _players.length; index++)
        Text('${_players[index]} · ${_scores[index]} points'),
      OutlinedButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ResultsScreen()),
          );
        },
        child: const Text('Preview Results & Review'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Back to Game Setup'),
      ),
    ];
  }
}
