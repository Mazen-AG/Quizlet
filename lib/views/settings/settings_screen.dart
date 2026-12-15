import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/sync/sync_service.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/validation/validators.dart';
import '../../viewmodels/session_view_model.dart';
import '../routes.dart';

/// Theme, nickname, sync status and sign-out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editNickname(BuildContext context) async {
    final session = context.read<SessionViewModel>();
    final controller = TextEditingController(text: session.player?.nickname);
    final formKey = GlobalKey<FormState>();
    final nickname = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change nickname'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            maxLength: 15,
            autofocus: true,
            validator: Validators.nickname,
            decoration: const InputDecoration(labelText: 'Nickname'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, controller.text);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (nickname == null) return;
    final ok = await session.changeNickname(nickname);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Nickname saved' : session.error ?? 'Failed'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    final sync = context.watch<SyncService>();
    final session = context.watch<SessionViewModel>();
    final services = context.read<AppServices>();
    final player = session.player;

    final appearance = <Widget>[
      Text('Theme', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(
            value: ThemeMode.light,
            icon: Icon(Icons.light_mode_outlined),
            label: Text('Light'),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: Icon(Icons.dark_mode_outlined),
            label: Text('Dark'),
          ),
          ButtonSegment(
            value: ThemeMode.system,
            icon: Icon(Icons.brightness_auto_outlined),
            label: Text('System'),
          ),
        ],
        selected: {theme.mode},
        onSelectionChanged: (mode) => theme.setMode(mode.first),
      ),
      const SizedBox(height: 16),
      ListTile(
        leading: const Icon(Icons.dns_outlined),
        title: const Text('Environment'),
        subtitle: Text(
          '${services.env.name} · ${services.env.triviaBaseUrl} · '
          'Firebase ${services.firebaseReady ? 'on' : 'off'}',
        ),
      ),
    ];

    final account = <Widget>[
      ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: const Text('Nickname'),
        subtitle: Text(player?.nickname ?? ''),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _editNickname(context),
      ),
      ListTile(
        leading: const Icon(Icons.cloud_sync_outlined),
        title: const Text('Waiting uploads'),
        subtitle: Text(
          [
            sync.isOnline ? 'Online' : 'Offline',
            '${sync.pendingCount} waiting',
            if (sync.lastError != null) sync.lastError!,
          ].join(' · '),
        ),
        trailing: TextButton(
          onPressed: sync.isSyncing ? null : sync.flush,
          child: const Text('Sync now'),
        ),
      ),
      const Divider(height: 32),
      ListTile(
        leading: const Icon(Icons.logout),
        title: Text(player?.isGuest == true ? 'Leave guest mode' : 'Sign out'),
        onTap: () async {
          await session.signOut();
          if (!context.mounted) return;
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Tablet or landscape: appearance on the left, account on the right.
            if (constraints.maxWidth >= 720) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 32,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: appearance,
                          ),
                        ),
                        Expanded(child: Column(children: account)),
                      ],
                    ),
                  ),
                ),
              );
            }
            // Phone: one column.
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ...appearance,
                    const Divider(height: 32),
                    ...account,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
