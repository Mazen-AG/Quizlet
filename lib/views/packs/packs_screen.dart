import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/models/models.dart';
import '../../viewmodels/packs_view_model.dart';
import '../../viewmodels/session_view_model.dart';
import '../routes.dart';
import '../widgets/async_body.dart';

/// Custom question packs: create, edit, share by code, import and play.
/// Packs are stored in SQLite, so they can be played offline.
class PacksScreen extends StatelessWidget {
  const PacksScreen({super.key});

  void _showMessage(BuildContext context) {
    final message = context.read<PacksViewModel>().takeMessage();
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit(BuildContext context, [QuestionPack? pack]) async {
    await Navigator.of(
      context,
    ).pushNamed(AppRoutes.packEditor, arguments: pack);
    if (context.mounted) await context.read<PacksViewModel>().load();
  }

  Future<void> _import(BuildContext context) async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import a pack'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          maxLength: 6,
          decoration: const InputDecoration(labelText: 'Share code'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (code == null || code.trim().isEmpty || !context.mounted) return;
    await context.read<PacksViewModel>().import(code);
    if (context.mounted) _showMessage(context);
  }

  void _play(BuildContext context, QuestionPack pack) {
    Navigator.of(context).pushNamed(
      AppRoutes.game,
      arguments: GameSettings(
        mode: GameMode.pack,
        questionCount: pack.questions.length,
        fixedQuestions: [
          // Shuffle the options again for every play.
          for (final q in pack.questions)
            TriviaQuestion.create(
              id: q.id,
              text: q.text,
              correctAnswer: q.correctAnswer,
              incorrectAnswers: q.incorrectAnswers,
              category: pack.title,
            ),
        ],
        packId: pack.id,
        title: pack.title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packs = context.watch<PacksViewModel>();
    final me = context.watch<SessionViewModel>().player;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Question Packs'),
        actions: [
          IconButton(
            tooltip: 'Import by code',
            icon: const Icon(Icons.download_outlined),
            onPressed: () => _import(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context),
        icon: const Icon(Icons.add),
        label: const Text('New pack'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: packs.loading && packs.items.isEmpty
                ? const StatusMessage(loading: true)
                : packs.items.isEmpty
                ? const StatusMessage(
                    empty: 'No packs yet. Create one or import a shared code.',
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 600 ? 2 : 1;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisExtent: 170,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: packs.items.length,
                        itemBuilder: (context, index) {
                          final pack = packs.items[index];
                          final mine = pack.ownerId == me?.id;
                          return Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 4,
                                children: [
                                  Text(
                                    pack.title,
                                    style: theme.textTheme.titleMedium,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${pack.questions.length} questions'
                                    '${mine ? '' : ' · by ${pack.ownerNickname}'}'
                                    '${pack.isShared ? ' · code ${pack.shareCode}' : ''}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Expanded(
                                    child: Text(
                                      pack.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      FilledButton.tonalIcon(
                                        onPressed: pack.questions.isEmpty
                                            ? null
                                            : () => _play(context, pack),
                                        icon: const Icon(Icons.play_arrow),
                                        label: const Text('Play'),
                                      ),
                                      const Spacer(),
                                      if (mine) ...[
                                        IconButton(
                                          tooltip: 'Edit',
                                          icon: const Icon(Icons.edit_outlined),
                                          onPressed: () => _edit(context, pack),
                                        ),
                                        IconButton(
                                          tooltip: pack.isShared
                                              ? 'Copy share code'
                                              : 'Share',
                                          icon: const Icon(
                                            Icons.share_outlined,
                                          ),
                                          onPressed: () async {
                                            final shared = await packs.share(
                                              pack,
                                            );
                                            await Clipboard.setData(
                                              ClipboardData(
                                                text: shared.shareCode!,
                                              ),
                                            );
                                            if (context.mounted) {
                                              _showMessage(context);
                                            }
                                          },
                                        ),
                                      ],
                                      IconButton(
                                        tooltip: 'Delete',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => packs.delete(pack),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
