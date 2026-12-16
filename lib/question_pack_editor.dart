import 'package:flutter/material.dart';

import 'question_pack_store.dart';
import 'trivia_question.dart';

class QuestionPackEditor extends StatefulWidget {
  const QuestionPackEditor({super.key, required this.ownerUid, this.pack});

  final String ownerUid;
  final QuestionPack? pack;

  @override
  State<QuestionPackEditor> createState() => _QuestionPackEditorState();
}

class _QuestionPackEditorState extends State<QuestionPackEditor> {
  final _form = GlobalKey<FormState>();
  final _store = QuestionPackStore();
  late final _title = TextEditingController(text: widget.pack?.title);
  late final _questions = [...?widget.pack?.questions];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _editQuestion([int? index]) async {
    FocusScope.of(context).unfocus();
    final question = await showDialog<TriviaQuestion>(
      context: context,
      builder: (_) => _PackQuestionDialog(
        question: index == null ? null : _questions[index],
      ),
    );
    if (!mounted || question == null) return;
    setState(() {
      if (index == null) {
        _questions.add(question);
      } else {
        _questions[index] = question;
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_questions.length < 5) {
      setState(() => _error = 'Add at least 5 questions.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _store.save(
        ownerUid: widget.ownerUid,
        title: _title.text,
        questions: _questions,
        packId: widget.pack?.id,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message.toString());
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save the pack. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pack == null ? 'New pack' : 'Edit pack'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  TextFormField(
                    controller: _title,
                    readOnly: _saving,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Pack title'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a pack title.'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Questions (${_questions.length}/50)',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _questions.length; i++)
                    Card(
                      child: ListTile(
                        title: Text(_questions[i].text),
                        subtitle: Text(
                          'Correct: ${_questions[i].correctAnswer}',
                        ),
                        onTap: _saving ? null : () => _editQuestion(i),
                        trailing: IconButton(
                          tooltip: 'Remove question ${i + 1}',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: _saving
                              ? null
                              : () => setState(() {
                                  _questions.removeAt(i);
                                  _error = null;
                                }),
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _saving || _questions.length >= 50
                        ? null
                        : () => _editQuestion(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add question'),
                  ),
                  if (_error case final String message)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        message,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving…' : 'Save pack'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PackQuestionDialog extends StatefulWidget {
  const _PackQuestionDialog({this.question});

  final TriviaQuestion? question;

  @override
  State<_PackQuestionDialog> createState() => _PackQuestionDialogState();
}

class _PackQuestionDialogState extends State<_PackQuestionDialog> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.question?.text);
  late final _answers = [
    for (var i = 0; i < 4; i++)
      TextEditingController(text: widget.question?.answers[i]),
  ];
  late int? _correct = widget.question?.answers.indexOf(
    widget.question!.correctAnswer,
  );

  @override
  void dispose() {
    _text.dispose();
    for (final answer in _answers) {
      answer.dispose();
    }
    super.dispose();
  }

  String _letter(int index) => String.fromCharCode('A'.codeUnitAt(0) + index);

  void _saveQuestion() {
    if (!_form.currentState!.validate()) return;
    final answers = _answers
        .map((controller) => controller.text.trim())
        .toList();
    Navigator.of(context).pop(
      TriviaQuestion(
        text: _text.text.trim(),
        answers: answers,
        correctAnswer: answers[_correct!],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.question == null ? 'Add question' : 'Edit question'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            TextFormField(
              controller: _text,
              decoration: const InputDecoration(labelText: 'Question'),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a question.'
                  : null,
            ),
            for (var i = 0; i < _answers.length; i++)
              TextFormField(
                controller: _answers[i],
                decoration: InputDecoration(labelText: 'Answer ${_letter(i)}'),
                textInputAction: TextInputAction.next,
                validator: (value) {
                  final text = value?.trim().toLowerCase() ?? '';
                  if (text.isEmpty) return 'Enter an answer.';
                  final matches = _answers.where(
                    (answer) => answer.text.trim().toLowerCase() == text,
                  );
                  return matches.length > 1
                      ? 'Answers must be different.'
                      : null;
                },
              ),
            DropdownButtonFormField<int>(
              initialValue: _correct,
              decoration: const InputDecoration(labelText: 'Correct answer'),
              items: [
                for (var i = 0; i < _answers.length; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text('Answer ${_letter(i)}'),
                  ),
              ],
              onChanged: (value) => _correct = value,
              validator: (value) =>
                  value == null ? 'Choose the correct answer.' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveQuestion,
          child: const Text('Save question'),
        ),
      ],
    );
  }
}
