import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/sync/sync_service.dart';

/// Shows online/offline and how many results are waiting to upload.
class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncService>();
    final colors = Theme.of(context).colorScheme;
    final (icon, label) = switch (sync) {
      _ when sync.isSyncing => (Icons.sync, 'Syncing…'),
      _ when !sync.isOnline => (
        Icons.cloud_off_outlined,
        sync.pendingCount == 0
            ? 'Offline'
            : 'Offline · ${sync.pendingCount} waiting',
      ),
      _ when sync.pendingCount > 0 => (
        Icons.cloud_upload_outlined,
        '${sync.pendingCount} waiting',
      ),
      _ => (Icons.cloud_done_outlined, 'Synced'),
    };
    return ActionChip(
      avatar: Icon(icon, size: 18, color: colors.primary),
      label: Text(label),
      tooltip: 'Upload waiting results now',
      onPressed: sync.isSyncing ? null : sync.flush,
    );
  }
}
