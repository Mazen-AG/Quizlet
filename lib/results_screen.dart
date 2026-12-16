import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'daily_progress.dart';
import 'match_history_store.dart';
import 'match_result.dart';
import 'player_store.dart';
import 'score_sync_controller.dart';
import 'voice_command_button.dart';
import 'voice_commands.dart';
import 'voice_service.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    super.key,
    required this.result,
    this.owner,
    this.isPack = false,
    this.challengeId,
    this.dailyOwnerUid,
    this.dailyDate,
    this.onSaved,
  });

  final MatchResult result;
  final LocalPlayer? owner;
  final bool isPack;
  final String? challengeId;
  final String? dailyOwnerUid;
  final DateTime? dailyDate;
  final VoidCallback? onSaved;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  Future<void>? _saveRequest;

  @override
  void initState() {
    super.initState();
    if (widget.owner != null) {
      _saveRequest = _saveResult();
    }
  }

  Future<void> _saveResult() async {
    final sync = context.read<ScoreSyncController?>();
    final owner = widget.owner!;
    await MatchHistoryStore.instance.save(
      widget.result,
      owner: owner,
      isPack: widget.isPack,
      challengeId: widget.challengeId,
    );
    final dailyUid = widget.dailyOwnerUid;
    final dailyDate = widget.dailyDate;
    if (dailyUid != null && dailyDate != null && !widget.result.isSample) {
      await DailyProgressStore().record(dailyUid, dailyDate);
    }
    if (sync != null && sync.ownerUid == owner.uid && !widget.isPack) {
      unawaited(sync.sync());
    }
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final saveRequest = _saveRequest;
    final score = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        _ScoreCard(result: widget.result),
        if (saveRequest != null)
          FutureBuilder<void>(
            future: saveRequest,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Text('Saving to match history…');
              }
              if (snapshot.hasError) {
                return Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    const Text('Could not save this match.'),
                    TextButton(
                      onPressed: () => setState(() {
                        _saveRequest = _saveResult();
                      }),
                      child: const Text('Retry save'),
                    ),
                  ],
                );
              }
              return const Text('Saved to match history');
            },
          ),
      ],
    );
    final review = _AnswerReview(result: widget.result);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Results & Review'),
        actions: [
          VoiceCommandButton(
            commands: const {
              'read': ['read', 'score', 'result', 'read score'],
              'back': ['back', 'home', 'done', 'close'],
            },
            onCommand: (action) {
              if (action == 'read') {
                unawaited(
                  VoiceService.instance.speak(resultScript(widget.result)),
                );
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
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
                        SizedBox(width: 260, child: score),
                        Expanded(child: review),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 20,
                    children: [score, review],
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
  const _ScoreCard({required this.result});

  final MatchResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final ink = colors.onPrimaryContainer;
    final correct = result.answers
        .where((answer) => answer.outcome == AnswerOutcome.correct)
        .length;
    final totalSeconds = result.answers.fold<int>(
      0,
      (total, answer) => total + answer.seconds,
    );
    final isSolo = result.players.length == 1;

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
                    result.isSample
                        ? 'Sample round'
                        : isSolo
                        ? 'Solo round'
                        : 'Pass-and-play',
                    style: theme.textTheme.titleMedium?.copyWith(color: ink),
                  ),
                ),
              ],
            ),
            Text(
              '${result.category} · ${result.difficulty}',
              style: theme.textTheme.bodyMedium?.copyWith(color: ink),
            ),
            Text(
              isSolo ? 'Final score' : 'Player scores',
              style: theme.textTheme.labelLarge?.copyWith(color: ink),
            ),
            if (isSolo)
              Text(
                '${result.players.single.score} pts',
                style: theme.textTheme.displaySmall?.copyWith(color: ink),
              )
            else
              for (final player in result.players)
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: Text(
                        player.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: ink,
                        ),
                      ),
                    ),
                    Text(
                      '${player.score} pts',
                      style: theme.textTheme.titleMedium?.copyWith(color: ink),
                    ),
                  ],
                ),
            LinearProgressIndicator(
              value: result.answers.isEmpty
                  ? 0
                  : correct / result.answers.length,
              color: colors.primary,
              backgroundColor: colors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              semanticsLabel:
                  '$correct of ${result.answers.length} answers correct',
            ),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  '$correct of ${result.answers.length} correct',
                  style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                ),
                Text(
                  '${totalSeconds}s total',
                  style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerReview extends StatelessWidget {
  const _AnswerReview({required this.result});

  final MatchResult result;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text('Answer review', style: Theme.of(context).textTheme.titleLarge),
        for (var index = 0; index < result.answers.length; index++)
          _ReviewCard(
            number: index + 1,
            answer: result.answers[index],
            playerName: result.players.length > 1
                ? result.players[result.answers[index].playerIndex].name
                : null,
          ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.number,
    required this.answer,
    this.playerName,
  });

  final int number;
  final MatchAnswer answer;
  final String? playerName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (icon, background, foreground) = switch (answer.outcome) {
      AnswerOutcome.correct => (
        Icons.check_circle_outline,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      AnswerOutcome.incorrect => (
        Icons.cancel_outlined,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      AnswerOutcome.skipped => (
        Icons.skip_next,
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
      AnswerOutcome.timedOut => (
        Icons.schedule,
        colors.surfaceContainerHighest,
        colors.onSurface,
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
                  label: Text(answer.outcome.label),
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                  ),
                ),
                Text(
                  '${answer.seconds}s taken',
                  style: theme.textTheme.labelMedium,
                ),
                if (playerName != null)
                  Text(playerName!, style: theme.textTheme.labelMedium),
              ],
            ),
            Text(
              '$number. ${answer.question}',
              style: theme.textTheme.titleMedium,
            ),
            Text('Answer given: ${answer.selectedAnswer ?? 'No answer'}'),
            Text('Correct answer: ${answer.correctAnswer}'),
          ],
        ),
      ),
    );
  }
}
