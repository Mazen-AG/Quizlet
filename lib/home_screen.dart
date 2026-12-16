import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'challenge_details_screen.dart';
import 'challenges_screen.dart';
import 'daily_challenge_screen.dart';
import 'daily_progress.dart';
import 'game_setup_screen.dart';
import 'nickname_dialog.dart';
import 'profilePage.dart';
import 'profile_view_model.dart';
import 'question_packs_screen.dart';
import 'quiz_notifications.dart';
import 'score_sync_controller.dart';
import 'voice_command_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const _cardGap = 12.0;
  final _notifications = QuizNotifications.instance;
  final _dailyStore = DailyProgressStore();
  late var _daily = _loadDailyProgress();
  Timer? _notificationTimer;

  Future<DailyProgress> _loadDailyProgress() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? const DailyProgress(null, 0) : _dailyStore.load(uid);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notifications.tapped.addListener(_openNotification);
    _openNotification();
    _startNotificationChecks();
  }

  void _startNotificationChecks() {
    _notificationTimer?.cancel();
    if (!QuizNotifications.supported) return;
    void check() =>
        unawaited(_notifications.check(FirebaseAuth.instance.currentUser));
    check();
    _notificationTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => check(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {
        _daily = _loadDailyProgress();
      });
      _startNotificationChecks();
    } else {
      _notificationTimer?.cancel();
    }
  }

  void _openNotification() {
    final payload = _notifications.tapped.value;
    if (payload == null) return;
    _notifications.tapped.value = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final parts = payload.split('|');
      final user = FirebaseAuth.instance.currentUser;
      if (parts.length != 2 || user == null || user.uid != parts.first) return;
      if (parts.last == 'daily') {
        _openDaily(context);
      } else if (!user.isAnonymous) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ChallengeDetailsScreen(id: parts.last, uid: user.uid),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    _notifications.tapped.removeListener(_openNotification);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _openDaily(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => DailyChallengeScreen(uid: uid)),
    );
    if (!mounted) return;
    setState(() {
      _daily = _loadDailyProgress();
    });
  }

  void _openChallenges(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sign in with an account to challenge a friend.'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ChallengesScreen(uid: user.uid)),
    );
  }

  void _openGameSetup(BuildContext context, {bool passAndPlay = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameSetupScreen(initialPassAndPlay: passAndPlay),
      ),
    );
  }

  void _openQuestionPacks(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionPacksScreen(
          ownerUid: user.uid,
          canShare: !user.isAnonymous,
        ),
      ),
    );
  }

  void _voiceCommand(BuildContext context, String action) {
    switch (action) {
      case 'daily':
        _openDaily(context);
      case 'solo':
        _openGameSetup(context);
      case 'passAndPlay':
        _openGameSetup(context, passAndPlay: true);
      case 'challenge':
        _openChallenges(context);
      case 'packs':
        _openQuestionPacks(context);
      case 'profile':
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const profilePage()),
        );
    }
  }

  Future<void> _signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      unawaited(
        _notifications.clear().catchError((Object error) {
          debugPrint('Could not clear notifications: $error');
        }),
      );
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
    final player = context.watch<ProfileViewModel>().player;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        actions: [
          VoiceCommandButton(
            commands: const {
              'daily': ['daily', 'daily challenge', 'today'],
              'solo': ['solo', 'play', 'new game', 'start'],
              'passAndPlay': ['pass and play', 'pass-and-play', 'friends here'],
              'challenge': ['challenge', 'challenge a friend', 'friend'],
              'packs': ['packs', 'question packs', 'custom pack'],
              'profile': ['profile', 'leaderboard', 'rankings', 'settings'],
            },
            onCommand: (action) => _voiceCommand(context, action),
          ),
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
                      if (player != null &&
                          !player.isGuest &&
                          player.displayName == null)
                        Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: const Icon(Icons.person_add_alt_1_outlined),
                            title: const Text('Choose a nickname'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => showNicknameDialog(context),
                          ),
                        ),
                      _cardGroup(cardWidth, [
                        _highlightCard(
                          theme,
                          icon: Icons.calendar_today_outlined,
                          title: 'Daily challenge',
                          detail: '10 questions',
                          background: colors.primaryContainer,
                          foreground: colors.onPrimaryContainer,
                          onTap: () => _openDaily(context),
                        ),
                        FutureBuilder(
                          future: _daily,
                          builder: (context, snapshot) {
                            final days = snapshot.data?.streak(DateTime.now());
                            return _highlightCard(
                              theme,
                              icon: Icons.local_fire_department_outlined,
                              title: days == null
                                  ? 'Streak'
                                  : '$days ${days == 1 ? 'day' : 'days'}',
                              detail: 'Current streak',
                              background: colors.secondaryContainer,
                              foreground: colors.onSecondaryContainer,
                            );
                          },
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
                          onTap: () => _openChallenges(context),
                        ),
                        _modeCard(
                          context,
                          icon: Icons.layers_outlined,
                          title: 'Question packs',
                          detail: 'Play a custom set',
                          onTap: () => _openQuestionPacks(context),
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
