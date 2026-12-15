import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/game/challenge_result.dart';
import '../../data/models/models.dart';
import '../../viewmodels/profile_view_model.dart';
import '../routes.dart';
import '../widgets/async_body.dart';

/// Leaderboards & Profile: global and weekly rankings, sent and received
/// challenges, match history and accuracy by category.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileViewModel>();
    return DefaultTabController(
      length: 4,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Leaderboards & Profile'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: profile.loadAll,
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.settings),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.leaderboard_outlined), text: 'Rankings'),
              Tab(icon: Icon(Icons.flag_outlined), text: 'Challenges'),
              Tab(icon: Icon(Icons.history), text: 'History'),
              Tab(icon: Icon(Icons.insights_outlined), text: 'Stats'),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: const TabBarView(
                children: [
                  _RankingsTab(),
                  _ChallengesTab(),
                  _HistoryTab(),
                  _StatsTab(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = context.watch<ProfileViewModel>();
    final player = profile.player;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          spacing: 16,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              child: Text(
                player.nickname.characters.first.toUpperCase(),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: colors.onPrimary,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    player.nickname,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    player.isGuest
                        ? 'Guest · offline only'
                        : player.email ?? '',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  Text(
                    '${profile.gamesPlayed} games · ${profile.totalScore} pts · '
                    '${profile.streak}-day streak',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankingsTab extends StatefulWidget {
  const _RankingsTab();

  @override
  State<_RankingsTab> createState() => _RankingsTabState();
}

class _RankingsTabState extends State<_RankingsTab> {
  bool _weekly = false;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileViewModel>();
    final list = _weekly ? profile.weekly : profile.global;
    final rankings = <Widget>[
      SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Global')),
            ButtonSegment(value: true, label: Text('This week')),
          ],
          selected: {_weekly},
          onSelectionChanged: (value) => setState(() => _weekly = value.first),
        ),
        const SizedBox(height: 8),
        StatusMessage(
          loading: list.loading,
          error: list.error,
          empty: list.items.isEmpty ? 'No scores yet. Be the first!' : null,
          onRetry: profile.loadLeaderboards,
        ),
        for (final entry in list.items)
          _LeaderboardTile(
            entry: entry,
            isMe: entry.playerId == profile.player.id,
          ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Tablet or landscape: profile card on the left, rankings on the right.
        if (constraints.maxWidth >= 720) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                width: 320,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: _ProfileHeader(),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: rankings,
                ),
              ),
            ],
          );
        }
        // Phone: one column.
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _ProfileHeader(),
            const SizedBox(height: 16),
            ...rankings,
          ],
        );
      },
    );
  }
}

class _LeaderboardTile extends StatelessWidget {
  const _LeaderboardTile({required this.entry, required this.isMe});

  final LeaderboardEntry entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (background, foreground) = switch (entry.rank) {
      1 => (colors.primary, colors.onPrimary),
      2 => (colors.secondary, colors.onSecondary),
      3 => (colors.tertiary, colors.onTertiary),
      _ => (colors.surfaceContainerHighest, colors.onSurface),
    };
    return ListTile(
      tileColor: isMe ? colors.primaryContainer : null,
      leading: CircleAvatar(
        backgroundColor: background,
        foregroundColor: foreground,
        child: Text('${entry.rank}'),
      ),
      title: Text(isMe ? '${entry.nickname} (you)' : entry.nickname),
      trailing: Text(
        '${entry.score} pts',
        style: theme.textTheme.titleSmall?.copyWith(color: colors.primary),
      ),
    );
  }
}

class _ChallengesTab extends StatelessWidget {
  const _ChallengesTab();

  Future<void> _play(BuildContext context, Challenge challenge) async {
    final profile = context.read<ProfileViewModel>();
    final (settings, message) = await profile.playChallenge(challenge);
    if (!context.mounted) return;
    if (settings == null) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message ?? '')));
      return;
    }
    await Navigator.of(context).pushNamed(AppRoutes.game, arguments: settings);
    await profile.loadChallenges();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.watch<ProfileViewModel>();
    final me = profile.player.id;

    Widget tile(Challenge challenge, {required bool received}) {
      final outcome = compareChallenge(challenge, me);
      final played = challenge.hasPlayed(me);
      final opponent = received ? challenge.fromNickname : challenge.toNickname;
      final status = switch (outcome) {
        ChallengeOutcome.won => 'You won',
        ChallengeOutcome.lost => 'You lost',
        ChallengeOutcome.draw => 'Draw',
        ChallengeOutcome.waiting =>
          played ? 'Waiting for $opponent' : 'Your turn',
      };
      return Card(
        child: ListTile(
          leading: Icon(received ? Icons.call_received : Icons.call_made),
          title: Text(received ? 'From $opponent' : 'To $opponent'),
          subtitle: Text(
            '${challenge.categoryName} · ${challenge.questions.length} '
            'questions · $status',
          ),
          trailing: !played
              ? FilledButton(
                  onPressed: () => _play(context, challenge),
                  child: const Text('Play'),
                )
              : null,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () async {
            await Navigator.of(context).pushNamed(AppRoutes.challenge);
            await profile.loadChallenges();
          },
          icon: const Icon(Icons.flag_outlined),
          label: const Text('Challenge a friend'),
        ),
        StatusMessage(
          loading: profile.challenges.loading,
          error: profile.challenges.error,
          empty: profile.challenges.items.isEmpty ? 'No challenges yet.' : null,
          onRetry: profile.loadChallenges,
        ),
        if (profile.received.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Received', style: theme.textTheme.titleMedium),
          for (final challenge in profile.received)
            tile(challenge, received: true),
        ],
        if (profile.sent.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Sent', style: theme.textTheme.titleMedium),
          for (final challenge in profile.sent)
            tile(challenge, received: false),
        ],
      ],
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileViewModel>();
    final history = profile.history;
    final localizations = MaterialLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StatusMessage(
          loading: history.loading,
          empty: history.items.isEmpty ? 'Finished games appear here.' : null,
        ),
        for (final match in history.items)
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${match.correctCount}')),
              title: Text(match.categoryName),
              subtitle: Text(
                '${localizations.formatShortDate(match.finishedAt)} · '
                '${match.mode.name} · ${match.correctCount}/${match.questionCount} correct',
              ),
              trailing: Text('${match.totalScore} pts'),
              onTap: () => Navigator.of(
                context,
              ).pushNamed(AppRoutes.results, arguments: match.id),
            ),
          ),
      ],
    );
  }
}

class _StatsTab extends StatelessWidget {
  const _StatsTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = context.watch<ProfileViewModel>();
    final accuracy = profile.accuracy;

    final overall = Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text('Overall accuracy', style: theme.textTheme.titleMedium),
            Text(
              '${(profile.overallAccuracy * 100).round()}%',
              style: theme.textTheme.displaySmall,
            ),
          ],
        ),
      ),
    );

    final byCategory = <Widget>[
      Text('Accuracy by category', style: theme.textTheme.titleMedium),
      StatusMessage(
        loading: accuracy.loading,
        empty: accuracy.items.isEmpty ? 'Play a game to see your stats.' : null,
      ),
      // A simple horizontal bar chart, coloured by the theme.
      for (final item in accuracy.items)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                '${item.categoryName} · ${item.correct}/${item.answered} '
                '(${(item.accuracy * 100).round()}%)',
              ),
              LinearProgressIndicator(
                value: item.accuracy,
                minHeight: 12,
                borderRadius: BorderRadius.circular(6),
                semanticsLabel: '${item.categoryName} accuracy',
              ),
            ],
          ),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        // Tablet or landscape: overall card on the left, chart on the right.
        if (constraints.maxWidth >= 720) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 280,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: overall,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: byCategory,
                ),
              ),
            ],
          );
        }
        // Phone: one column.
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [overall, const SizedBox(height: 16), ...byCategory],
        );
      },
    );
  }
}
