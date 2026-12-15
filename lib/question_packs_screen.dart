import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game_settings.dart';
import 'question_pack_editor.dart';
import 'question_pack_store.dart';
import 'question_screen.dart';
import 'shared_question_pack_store.dart';

class QuestionPacksScreen extends StatefulWidget {
  const QuestionPacksScreen({
    super.key,
    required this.ownerUid,
    required this.canShare,
  });

  final String ownerUid;
  final bool canShare;

  @override
  State<QuestionPacksScreen> createState() => _QuestionPacksScreenState();
}

class _QuestionPacksScreenState extends State<QuestionPacksScreen> {
  final _store = QuestionPackStore();
  late final _sharedStore = SharedQuestionPackStore(FirebaseFirestore.instance);
  late var _packs = _store.list(widget.ownerUid);
  bool _busy = false;

  void _refresh() => setState(() => _packs = _store.list(widget.ownerUid));

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(
    Future<void> Function() action, {
    required String failureMessage,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException catch (error) {
      if (mounted) _showMessage(error.message);
    } on ArgumentError catch (error) {
      if (mounted) _showMessage(error.message.toString());
    } catch (_) {
      if (mounted) _showMessage(failureMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<QuestionPack> _loadPack(int id) async {
    final pack = await _store.load(widget.ownerUid, id);
    if (pack == null) {
      throw const FormatException('This pack could not be found.');
    }
    return pack;
  }

  Future<void> _edit([int? id]) => _run(() async {
    final pack = id == null ? null : await _loadPack(id);
    if (!mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            QuestionPackEditor(ownerUid: widget.ownerUid, pack: pack),
      ),
    );
    if (mounted && saved == true) _refresh();
  }, failureMessage: 'Could not open the pack editor. Try again.');

  Future<void> _play(int id) => _run(() async {
    final pack = await _loadPack(id);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => QuestionScreen(
          settings: GameSettings(
            category: pack.title,
            difficulty: 'Custom pack',
            questionCount: pack.questions.length,
            playerNames: const [],
          ),
          loadQuestions: (_) async => pack.questions,
        ),
      ),
    );
  }, failureMessage: 'Could not play this pack. Try again.');

  Future<void> _share(int id) async {
    if (!widget.canShare) {
      _showMessage('Sign in with an account to share packs.');
      return;
    }
    await _run(
      () async {
        final pack = await _loadPack(id);
        final code = await _sharedStore.publish(
          pack,
          ownerUid: widget.ownerUid,
        );
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Share pack'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                const Text(
                  'A signed-in player can import a copy with this code.',
                ),
                SelectableText(code),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Done'),
              ),
              FilledButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code));
                  if (!dialogContext.mounted || !mounted) return;
                  Navigator.of(dialogContext).pop();
                  _showMessage('Pack code copied.');
                },
                child: const Text('Copy code'),
              ),
            ],
          ),
        );
      },
      failureMessage:
          'Could not share the pack. Check your connection and try again.',
    );
  }

  Future<void> _import() async {
    if (!widget.canShare) {
      _showMessage('Sign in with an account to import shared packs.');
      return;
    }
    final form = GlobalKey<FormState>();
    var packCode = '';
    final code = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        void submit() {
          if (form.currentState!.validate()) {
            Navigator.of(dialogContext).pop(packCode.trim());
          }
        }

        return AlertDialog(
          title: const Text('Import pack'),
          content: Form(
            key: form,
            child: TextFormField(
              decoration: const InputDecoration(labelText: 'Pack code'),
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (value) => packCode = value,
              onFieldSubmitted: (_) => submit(),
              validator: (value) =>
                  SharedQuestionPackStore.isShareCode(value?.trim() ?? '')
                  ? null
                  : 'Enter the 20-character pack code.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('Import')),
          ],
        );
      },
    );
    if (!mounted || code == null) return;
    await _run(
      () async {
        final pack = await _sharedStore.fetch(code);
        await _store.save(
          ownerUid: widget.ownerUid,
          title: pack.title,
          questions: pack.questions,
        );
        if (!mounted) return;
        _refresh();
        _showMessage('Pack imported.');
      },
      failureMessage:
          'Could not import the pack. Check your connection and try again.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Question packs')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder(
              future: _packs,
              builder: (context, snapshot) {
                final packs = snapshot.data;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _busy ? null : () => _edit(),
                          icon: const Icon(Icons.add),
                          label: const Text('New pack'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _busy ? null : _import,
                          icon: const Icon(Icons.download_outlined),
                          label: const Text('Import pack'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_busy) const LinearProgressIndicator(),
                    if (snapshot.hasError) ...[
                      const Text('Could not load your packs.'),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Retry'),
                      ),
                    ] else if (packs == null)
                      const Center(child: CircularProgressIndicator())
                    else if (packs.isEmpty)
                      const Text('No packs yet.')
                    else
                      for (final pack in packs)
                        Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                leading: const Icon(Icons.layers_outlined),
                                title: Text(pack.title),
                                subtitle: Text(
                                  '${pack.questionCount} questions',
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                                child: Wrap(
                                  children: [
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _play(pack.id),
                                      child: const Text('Play'),
                                    ),
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _edit(pack.id),
                                      child: const Text('Edit'),
                                    ),
                                    TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _share(pack.id),
                                      child: const Text('Share'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
