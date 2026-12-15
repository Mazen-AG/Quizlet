import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/game_view_model.dart';
import '../routes.dart';

/// Question, four options, countdown, score and the 50/50 and skip
/// lifelines. Options are one column on phones and a 2×2 grid on tablets or
/// in landscape. All state is in [GameViewModel], so rotating keeps the game
/// and the timer.
class QuestionScreen extends StatelessWidget {
  const QuestionScreen({super.key});

  Future<bool> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave this game?'),
        content: const Text('Your progress in this round will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep playing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameViewModel>();

    // When the match is saved, replace this screen with the results.
    if (game.phase == GamePhase.finished && game.matchId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        Navigator.of(
          context,
        ).pushReplacementNamed(AppRoutes.results, arguments: game.matchId);
      });
    }

    final inProgress =
        game.phase == GamePhase.playing || game.phase == GamePhase.answered;

    return PopScope(
      canPop: !inProgress,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave(context) && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(game.settings.title ?? 'Question')),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= 600 ||
                  MediaQuery.orientationOf(context) == Orientation.landscape;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: switch (game.phase) {
                      GamePhase.loading || GamePhase.finished => const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      GamePhase.error => _ErrorView(game: game),
                      _ => _QuestionView(game: game, wide: wide),
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.game});

  final GameViewModel game;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Icon(Icons.wifi_off, color: Theme.of(context).colorScheme.error),
        Text(
          game.error ?? 'Something went wrong.',
          textAlign: TextAlign.center,
        ),
        FilledButton(onPressed: game.start, child: const Text('Try again')),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back'),
        ),
      ],
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({required this.game, required this.wide});

  final GameViewModel game;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final question = game.question;
    final answered = game.phase == GamePhase.answered;
    final player = game.currentPlayer;

    final options = [
      for (var index = 0; index < question.answers.length; index++)
        if (!game.hiddenAnswers.contains(question.answers[index]))
          _AnswerButton(game: game, index: index),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (game.fromCache)
          Card(
            margin: EdgeInsets.zero,
            color: colors.tertiaryContainer,
            child: ListTile(
              leading: Icon(Icons.cloud_off, color: colors.onTertiaryContainer),
              title: Text(
                'Offline: playing saved questions',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: colors.onTertiaryContainer,
                ),
              ),
            ),
          ),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            Text('Question ${game.index + 1} of ${game.questions.length}'),
            if (game.players.length > 1)
              Text(
                '${game.players[player]}’s turn',
                style: theme.textTheme.labelLarge,
              ),
            Text('Score ${game.scoreOf(player)}'),
            if (game.streakOf(player) >= 2)
              Text('🔥 ${game.streakOf(player)} in a row'),
            Text('${game.secondsLeft}s left'),
          ],
        ),
        LinearProgressIndicator(
          value: game.secondsLeft / game.secondsPerQuestion,
          semanticsLabel: 'Time left',
          semanticsValue: '${game.secondsLeft} seconds',
        ),
        Card(
          margin: EdgeInsets.zero,
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              question.text,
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
            '${game.feedback} · +${game.lastPoints} · '
            'Correct answer: ${question.correctAnswer}',
            style: theme.textTheme.bodyLarge,
          ),
          FilledButton(
            onPressed: game.next,
            child: Text(game.isLastQuestion ? 'Finish round' : 'Next question'),
          ),
        ] else
          Wrap(
            spacing: 12,
            children: [
              OutlinedButton.icon(
                onPressed: game.canUseFiftyFifty ? game.useFiftyFifty : null,
                icon: const Icon(Icons.exposure_minus_2),
                label: const Text('50/50'),
              ),
              OutlinedButton.icon(
                onPressed: game.canSkip ? game.skip : null,
                icon: const Icon(Icons.skip_next),
                label: const Text('Skip'),
              ),
            ],
          ),
        Text(
          game.settings.fixedQuestions != null
              ? 'Custom question set'
              : 'Questions from Open Trivia Database (CC BY-SA 4.0)',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({required this.game, required this.index});

  final GameViewModel game;
  final int index;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final answer = game.question.answers[index];
    final answered = game.phase == GamePhase.answered;
    final correct = answered && answer == game.question.correctAnswer;
    final wrong = answered && answer == game.selectedAnswer && !correct;

    return OutlinedButton(
      onPressed: answered ? null : () => game.answerAt(index),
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
