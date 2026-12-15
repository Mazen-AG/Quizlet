import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'match_history_screen.dart';
import 'player_store.dart';

class profilePage extends StatefulWidget {
  const profilePage({super.key});

  @override
  State<profilePage> createState() => _profilePageState();
}

class _profilePageState extends State<profilePage> {
  late final _user = FirebaseAuth.instance.currentUser;
  late final _localPlayer = _loadLocalPlayer();

  Future<LocalPlayer?> _loadLocalPlayer() async {
    final user = _user;
    if (user == null) return null;
    return PlayerStore().load(user.uid);
  }

  final List<_LeaderboardItem> _leaderboard = const [
    _LeaderboardItem(rank: 1, name: "Mazen Ahmed (You)", score: "2,450 pts", isCurrentUser: true),
    _LeaderboardItem(rank: 2, name: "Ahmed Mohamed", score: "2,310 pts"),
    _LeaderboardItem(rank: 3, name: "Mostafa Khaled", score: "2,180 pts"),
    _LeaderboardItem(rank: 4, name: "Mohamad Ahmed", score: "1,950 pts"),
    _LeaderboardItem(rank: 5, name: "Sara Hasan", score: "1,820 pts"),
    _LeaderboardItem(rank: 6, name: "Alaa Talaat", score: "1,740 pts"),
    _LeaderboardItem(rank: 7, name: "Omar Ahmed", score: "1,690 pts"),
    _LeaderboardItem(rank: 8, name: "Yassen Basel", score: "1,550 pts"),
    _LeaderboardItem(rank: 9, name: "Khaled Alaa", score: "1,420 pts"),
    _LeaderboardItem(rank: 10, name: "Ahmed Ali", score: "1,380 pts"),
  ];

  final List<String> _weekDays = const ["M", "T", "W", "T", "F", "S", "S"];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile Info"),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings clicked')),
              );
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Header Card
                FutureBuilder<LocalPlayer?>(
                  future: _localPlayer,
                  builder: (context, snapshot) {
                    final player = snapshot.data;
                    final displayName =
                        player?.displayName ?? _user?.displayName;
                    final isGuest =
                        player?.isGuest ?? _user?.isAnonymous ?? false;
                    var name = isGuest ? 'Guest' : 'Player';
                    if (displayName != null && displayName.trim().isNotEmpty) {
                      name = displayName;
                    }
                    return _buildProfileHeader(
                      theme,
                      colorScheme,
                      name: name,
                      email: player?.email ?? _user?.email,
                    );
                  },
                ),
                const SizedBox(height: 16),

                // Stats Summary (World Ranking, Points, Streak)
                _buildStatsRow(theme, colorScheme),
                const SizedBox(height: 16),

                Card(
                  color: colorScheme.surfaceContainerLow,
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Match history'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MatchHistoryScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Quiz Streak Card
                _buildStreakCard(theme, colorScheme),
                const SizedBox(height: 16),

                // Leaderboard Card
                _buildLeaderboardCard(theme, colorScheme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(
    ThemeData theme,
    ColorScheme colorScheme, {
    required String name,
    required String? email,
  }) {
    return Card(
      elevation: 2,
      color: colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: colorScheme.primary,
              child: Icon(
                Icons.person,
                size: 40,
                color: colorScheme.onPrimary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  if (email != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer.withValues(
                          alpha: 0.8,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(ThemeData theme, ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            theme,
            colorScheme,
            icon: Icons.emoji_events,
            iconColor: Colors.amber,
            label: "World Rank",
            value: "1st",
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            theme,
            colorScheme,
            icon: Icons.stars,
            iconColor: Colors.orangeAccent,
            label: "Total Score",
            value: "2,450",
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            theme,
            colorScheme,
            icon: Icons.whatshot,
            iconColor: Colors.deepOrangeAccent,
            label: "Streak",
            value: "7 Days",
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    ThemeData theme,
    ColorScheme colorScheme, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.whatshot, color: Colors.deepOrange),
                    const SizedBox(width: 8),
                    Text(
                      "Quiz Streak",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  "7/7 Days Active 🔥",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.deepOrange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(7, (index) {
                final day = _weekDays[index];
                return Column(
                  children: [
                    Text(
                      day,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          )
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.leaderboard, color: Colors.amber),
                const SizedBox(width: 8),
                Text(
                  "Leaderboard",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _leaderboard.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = _leaderboard[index];
                final isTop3 = item.rank <= 3;
                final rankColor = item.rank == 1
                    ? Colors.amber
                    : item.rank == 2
                        ? Colors.grey.shade400
                        : item.rank == 3
                            ? Colors.brown.shade300
                            : Colors.white54;

                return Container(
                  color: item.isCurrentUser
                      ? colorScheme.primaryContainer.withValues(alpha: 0.4)
                      : Colors.transparent,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: rankColor,
                      child: Text(
                        '${item.rank}',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: item.isCurrentUser ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    trailing: Text(
                      item.score,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardItem {
  final int rank;
  final String name;
  final String score;
  final bool isCurrentUser;

  const _LeaderboardItem({
    required this.rank,
    required this.name,
    required this.score,
    this.isCurrentUser = false,
  });
}
