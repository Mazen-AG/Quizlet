import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'game_setup_screen.dart';
import 'profilePage.dart';
import 'score_sync_controller.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _cardGap = 12.0;

  void _openGameSetup(BuildContext context, {bool passAndPlay = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameSetupScreen(initialPassAndPlay: passAndPlay),
      ),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
    } on FirebaseAuthException {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
          ),
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.account_circle),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const profilePage()),
              );
            },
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
                      // These values are samples for the MS1 layout.
                      _cardGroup(cardWidth, [
                        _highlightCard(
                          theme,
                          icon: Icons.calendar_today_outlined,
                          title: 'Daily challenge',
                          detail: 'Mixed trivia · 10 questions',
                          background: colors.primaryContainer,
                          foreground: colors.onPrimaryContainer,
                        ),
                        _highlightCard(
                          theme,
                          icon: Icons.local_fire_department_outlined,
                          title: '3 days',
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
                          onTap: () => _openGameSetup(context),
                        ),
                        _modeCard(
                          context,
                          icon: Icons.people_outline,
                          title: 'Pass-and-play',
                          detail: 'Share one device',
                          onTap: () =>
                              _openGameSetup(context, passAndPlay: true),
                        ),
                        _modeCard(
                          context,
                          icon: Icons.flag_outlined,
                          title: 'Challenge a friend',
                          detail: 'Send a trivia challenge',
                        ),
                        _modeCard(
                          context,
                          icon: Icons.layers_outlined,
                          title: 'Question packs',
                          detail: 'Play a custom set',
                        ),
                      ]),
                      Consumer<ScoreSyncController>(
                        builder: (context, sync, child) {
                          if (sync.pendingCount == 0 && !sync.hasFailed) {
                            return const SizedBox.shrink();
                          }
                          return Card(
                            child: ListTile(
                              leading: const Icon(Icons.sync),
                              title: Text(
                                sync.isSyncing
                                    ? 'Syncing scores…'
                                    : 'Scores waiting to sync',
                              ),
                              trailing: sync.isSyncing
                                  ? null
                                  : TextButton(
                                      onPressed: sync.sync,
                                      child: const Text('Retry'),
                                    ),
                            ),
                          );
                        },
                      ),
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
  }) {
    return Card(
      margin: EdgeInsets.zero,
      color: background,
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
          ],
        ),
      ),
    );
  }

  Widget _modeCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String detail,
    VoidCallback? onTap,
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
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap:
            onTap ??
            () {
              ScaffoldMessenger.of(context)
                ..removeCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(content: Text('$title will be available later.')),
                );
            },
      ),
    );
  }
}
