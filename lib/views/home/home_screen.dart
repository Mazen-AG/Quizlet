import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/home_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../routes.dart';
import '../widgets/sync_status_chip.dart';

/// Daily challenge, current streak and the four game modes.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _cardGap = 12.0;

  Future<void> _open(BuildContext context, String route, [Object? args]) async {
    await Navigator.of(context).pushNamed(route, arguments: args);
    // Refresh the streak and daily status after a game.
    if (!context.mounted) return;
    final player = context.read<SessionViewModel>().player;
    if (player != null) await context.read<HomeViewModel>().load(player);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final home = context.watch<HomeViewModel>();
    final player = context.watch<SessionViewModel>().player;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${player?.nickname ?? 'player'}'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        actions: [
          IconButton(
            tooltip: 'Leaderboards & profile',
            icon: const Icon(Icons.leaderboard_outlined),
            onPressed: () => _open(context, AppRoutes.profile),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _open(context, AppRoutes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final cardWidth = width >= 600
                      ? (width - _cardGap) / 2
                      : width;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      const Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: SyncStatusChip(),
                      ),
                      _cardGroup(cardWidth, [
                        _highlightCard(
                          theme,
                          icon: home.dailyDone
                              ? Icons.check_circle_outline
                              : Icons.calendar_today_outlined,
                          title: 'Daily challenge',
                          detail: home.dailyDone
                              ? 'Done for today · come back tomorrow'
                              : '${home.dailyCategory.shortName} · 10 questions',
                          background: colors.primaryContainer,
                          foreground: colors.onPrimaryContainer,
                          onTap: home.dailyDone
                              ? null
                              : () => _open(
                                  context,
                                  AppRoutes.game,
                                  home.dailySettings,
                                ),
                        ),
                        _highlightCard(
                          theme,
                          icon: Icons.local_fire_department_outlined,
                          title: home.streak == 1
                              ? '1 day'
                              : '${home.streak} days',
                          detail: 'Current streak',
                          background: colors.secondaryContainer,
                          foreground: colors.onSecondaryContainer,
                        ),
                      ]),
                      Text('Game modes', style: theme.textTheme.titleLarge),
                      _cardGroup(cardWidth, [
                        _modeCard(
                          context,
                          icon: Icons.person_outline,
                          title: 'Solo',
                          detail: 'Play on your own',
                          onTap: () => _open(context, AppRoutes.gameSetup),
                        ),
                        _modeCard(
                          context,
                          icon: Icons.people_outline,
                          title: 'Pass-and-play',
                          detail: '2–4 players on one device',
                          onTap: () =>
                              _open(context, AppRoutes.gameSetup, true),
                        ),
                        _modeCard(
                          context,
                          icon: Icons.flag_outlined,
                          title: 'Challenge a friend',
                          detail: 'Send the same questions to beat',
                          onTap: () => _open(context, AppRoutes.challenge),
                        ),
                        _modeCard(
                          context,
                          icon: Icons.layers_outlined,
                          title: 'Question packs',
                          detail: 'Create, share and play custom sets',
                          onTap: () => _open(context, AppRoutes.packs),
                        ),
                      ]),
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

  Widget _cardGroup(double width, List<Widget> cards) {
    return Wrap(
      spacing: _cardGap,
      runSpacing: _cardGap,
      children: [for (final card in cards) SizedBox(width: width, child: card)],
    );
  }

  Widget _highlightCard(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String detail,
    required Color background,
    required Color foreground,
    VoidCallback? onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      color: background,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            spacing: 16,
            children: [
              Icon(icon, color: foreground, size: 28),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: foreground,
                      ),
                    ),
                    Text(
                      detail,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.play_arrow, color: foreground),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainerLow,
      child: ListTile(
        leading: Icon(icon, color: colors.primary),
        title: Text(title),
        subtitle: Text(detail),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
