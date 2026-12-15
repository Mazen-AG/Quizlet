import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/packs_view_model.dart';

/// Create or edit a pack. Each question needs text, four different options
/// and exactly one correct answer (picked with the radio buttons).
class PackEditorScreen extends StatelessWidget {
  const PackEditorScreen({super.key});

  Future<void> _save(BuildContext context) async {
    final editor = context.read<PackEditorViewModel>();
    final saved = await editor.save();
    if (!context.mounted) return;
    if (saved != null) {
      Navigator.of(context).pop(saved);
    } else if (editor.error != null) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(editor.error!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<PackEditorViewModel>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(editor.isNew ? 'New pack' : 'Edit pack'),
        actions: [
          TextButton.icon(
            onPressed: editor.saving ? null : () => _save(context),
            icon: const Icon(Icons.save_outlined),
            label: const Text('Save'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: editor.addQuestion,
        icon: const Icon(Icons.add),
        label: const Text('Question'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                TextFormField(
                  initialValue: editor.title,
                  decoration: const InputDecoration(labelText: 'Pack title'),
                  onChanged: (value) => editor.title = value,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: editor.description,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                  onChanged: (value) => editor.description = value,
                ),
                const SizedBox(height: 16),
                for (var q = 0; q < editor.questions.length; q++)
                  _QuestionEditor(
                    // A stable key keeps each field's text when one is removed.
                    key: ObjectKey(editor.questions[q]),
                    number: q,
                  ),
                if (editor.error != null)
                  Text(
                    editor.error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuestionEditor extends StatelessWidget {
  const _QuestionEditor({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final editor = context.watch<PackEditorViewModel>();
    final draft = editor.questions[number];
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: RadioGroup<int>(
          groupValue: draft.correctIndex,
          onChanged: (value) {
            if (value != null) editor.setCorrect(number, value);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                children: [
                  Text(
                    'Question ${number + 1}',
                    style: theme.textTheme.titleSmall,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Remove question',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: editor.questions.length > 1
                        ? () => editor.removeQuestion(number)
                        : null,
                  ),
                ],
              ),
              TextFormField(
                initialValue: draft.text,
                decoration: const InputDecoration(labelText: 'Question'),
                onChanged: (value) => draft.text = value,
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  Widget optionField(int option) => Row(
                    children: [
                      Radio<int>(value: option),
                      Expanded(
                        child: TextFormField(
                          initialValue: draft.options[option],
                          decoration: InputDecoration(
                            labelText:
                                'Option ${String.fromCharCode(65 + option)}'
                                '${draft.correctIndex == option ? ' (correct)' : ''}',
                          ),
                          onChanged: (value) => draft.options[option] = value,
                        ),
                      ),
                    ],
                  );
                  // Tablet or landscape: the four options as a 2x2 grid.
                  if (constraints.maxWidth >= 600) {
                    return Column(
                      spacing: 8,
                      children: [
                        for (final pair in const [
                          [0, 1],
                          [2, 3],
                        ])
                          Row(
                            spacing: 12,
                            children: [
                              Expanded(child: optionField(pair[0])),
                              Expanded(child: optionField(pair[1])),
                            ],
                          ),
                      ],
                    );
                  }
                  // Phone: one option per line.
                  return Column(
                    spacing: 8,
                    children: [for (var o = 0; o < 4; o++) optionField(o)],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
