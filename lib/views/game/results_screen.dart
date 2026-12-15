import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../viewmodels/results_view_model.dart';
import '../routes.dart';

/// Final score, each answer with the correct one, and the time taken.
/// Opened after a game and from the match history.
class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final results = context.watch<ResultsViewModel>();
    final match = results.match;

    return Scaffold(
      appBar: AppBar(title: const Text('Results & Review')),
      body: SafeArea(
        child: results.loading
            ? const Center(child: CircularProgressIndicator())
            : match == null
            ? const Center(child: Text('This match could not be found.'))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 680) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 16,
                            children: [
                              SizedBox(
                                width: 280,
                                child: _ScoreCard(match: match),
                              ),
                              Expanded(child: _AnswerReview(match: match)),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 20,
                          children: [
                            _ScoreCard(match: match),
                            _AnswerReview(match: match),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.match});

  final MatchRecord match;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = colors.onPrimaryContainer;
    final seconds = (match.durationMs / 1000).round();
    final ranking = match.playerScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              spacing: 12,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: const Icon(Icons.emoji_events_outlined),
                ),
                Expanded(
                  child: Text(
                    match.categoryName,
                    style: theme.textTheme.titleMedium?.copyWith(color: ink),
                  ),
                ),
              ],
            ),
            if (ranking.length > 1) ...[
              Text(
                '${ranking.first.key} wins!',
                style: theme.textTheme.headlineSmall?.copyWith(color: ink),
              ),
              for (final entry in ranking)
                Text(
                  '${entry.key} · ${entry.value} pts',
                  style: theme.textTheme.bodyLarge?.copyWith(color: ink),
                ),
            ] else ...[
              Text(
                'Final score',
                style: theme.textTheme.labelLarge?.copyWith(color: ink),
              ),
              Text.rich(
                TextSpan(
                  text: '${match.totalScore}',
                  children: [
                    TextSpan(
                      text: ' pts',
                      style: theme.textTheme.titleMedium?.copyWith(color: ink),
                    ),
                  ],
                ),
                style: theme.textTheme.displayMedium?.copyWith(color: ink),
              ),
            ],
            LinearProgressIndicator(
              value: match.accuracy,
              color: colors.primary,
              backgroundColor: colors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              semanticsLabel:
                  '${match.correctCount} of ${match.questionCount} answers correct',
            ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  '${match.correctCount} of ${match.questionCount} correct',
                  style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                ),
                Text(
                  '${seconds}s total',
                  style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).popUntil(
                (route) =>
                    route.settings.name == AppRoutes.home || route.isFirst,
              ),
              icon: const Icon(Icons.home_outlined),
              label: const Text('Back to home'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerReview extends StatelessWidget {
  const _AnswerReview({required this.match});

  final MatchRecord match;

  @override
  Widget build(BuildContext context) {
    final multiplayer = match.playerScores.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text('Answer review', style: Theme.of(context).textTheme.titleLarge),
        for (final answer in match.answers)
          _ReviewCard(
            question: '${answer.position + 1}. ${answer.question}',
            player: multiplayer ? answer.playerName : null,
            answer: answer.chosenAnswer,
            correctAnswer: answer.correctAnswer,
            seconds: (answer.timeTakenMs / 1000).round(),
            points: answer.points,
          ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.question,
    this.player,
    this.answer,
    required this.correctAnswer,
    required this.seconds,
    required this.points,
  });

  final String question;
  final String? player;
  final int points;
  final String? answer;
  final String correctAnswer;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (status, icon, background, foreground) = switch (answer) {
      null => (
        'No answer',
        Icons.schedule,
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
      _ when answer == correctAnswer => (
        'Correct',
        Icons.check_circle_outline,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      _ => (
        'Incorrect',
        Icons.cancel_outlined,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
    };

    return Card(
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Chip(
                  backgroundColor: background,
                  side: BorderSide.none,
                  avatar: Icon(icon, size: 16, color: foreground),
                  label: Text(status),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                  ),
                ),
                Text('${seconds}s taken', style: theme.textTheme.labelMedium),
                Text('+$points pts', style: theme.textTheme.labelMedium),
                if (player != null)
                  Text(player!, style: theme.textTheme.labelMedium),
              ],
            ),
            Text(question, style: theme.textTheme.titleMedium),
            Text('Your answer: ${answer ?? 'No answer'}'),
            Text('Correct answer: $correctAnswer'),
          ],
        ),
      ),
    );
  }
}
