import 'package:flutter/foundation.dart';

import '../data/local/question_pack_store.dart';
import '../models/trivia_question.dart';

/// View-model of the pack editor: the pack's questions while they are
/// edited, and saving the pack with the custom pack rules.
class QuestionPackEditorViewModel extends ChangeNotifier {
  /// [store] can be replaced in tests.
  QuestionPackEditorViewModel({
    required this.ownerUid,
    this.pack,
    QuestionPackStore? store,
  }) : _store = store ?? QuestionPackStore(),
       questions = [...?pack?.questions];

  static const minQuestions = 5;
  static const maxQuestions = 50;

  final String ownerUid;

  /// The pack being edited, or null for a new pack.
  final QuestionPack? pack;
  final QuestionPackStore _store;
  final List<TriviaQuestion> questions;

  bool saving = false;
  String? error;
  bool _disposed = false;

  bool get isNew => pack == null;
  bool get canAddMore => !saving && questions.length < maxQuestions;
  String get countLabel => 'Questions (${questions.length}/$maxQuestions)';

  static String? validateTitle(String? value) =>
      value == null || value.trim().isEmpty ? 'Enter a pack title.' : null;

  /// Adds [question], or replaces the one at [index].
  void putQuestion(TriviaQuestion question, {int? index}) {
    if (index == null) {
      if (questions.length >= maxQuestions) return;
      questions.add(question);
    } else {
      questions[index] = question;
    }
    error = null;
    _notify();
  }

  void removeQuestion(int index) {
    questions.removeAt(index);
    error = null;
    _notify();
  }

  /// Saves the pack with [title]. Returns true when it was saved; otherwise
  /// [error] says why.
  Future<bool> save(String title) async {
    if (saving) return false;
    if (questions.length < minQuestions) {
      error = 'Add at least $minQuestions questions.';
      _notify();
      return false;
    }
    saving = true;
    error = null;
    _notify();
    try {
      await _store.save(
        ownerUid: ownerUid,
        title: title,
        questions: questions,
        packId: pack?.id,
      );
      return true;
    } on ArgumentError catch (problem) {
      error = problem.message.toString();
      return false;
    } catch (_) {
      error = 'Could not save the pack. Try again.';
      return false;
    } finally {
      saving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
