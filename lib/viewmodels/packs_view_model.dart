import 'package:flutter/foundation.dart' hide Category;

import '../core/network/app_exception.dart';
import '../core/validation/validators.dart';
import '../data/models/models.dart';
import '../data/repositories/social_repository.dart';

/// The Question Packs list: local packs, sharing and importing.
class PacksViewModel extends ChangeNotifier {
  PacksViewModel(this._packs, {this.onQueued});

  final PackRepository _packs;

  /// Called after something was queued, to start a sync.
  final Future<void> Function()? onQueued;

  List<QuestionPack> _items = const [];
  bool _loading = false;
  String? _message;

  List<QuestionPack> get items => _items;
  bool get loading => _loading;

  /// A one-off message for a snackbar; read it with [takeMessage].
  String? takeMessage() {
    final message = _message;
    _message = null;
    return message;
  }

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    _items = await _packs.all();
    _loading = false;
    notifyListeners();
  }

  Future<QuestionPack> share(QuestionPack pack) async {
    final shared = await _packs.share(pack);
    _message =
        'Share code ${shared.shareCode}. It uploads when you are online.';
    await load();
    await onQueued?.call();
    return shared;
  }

  Future<bool> import(String code) async {
    try {
      final pack = await _packs.import(code);
      _message = 'Imported “${pack.title}”.';
      await load();
      return true;
    } on AppException catch (error) {
      _message = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> delete(QuestionPack pack) async {
    await _packs.delete(pack.id);
    await load();
  }
}

/// One editable question in the pack editor.
class DraftQuestion {
  DraftQuestion({
    this.text = '',
    List<String>? options,
    this.correctIndex = 0,
    this.id,
  }) : options = options ?? List.filled(4, '');

  factory DraftQuestion.from(TriviaQuestion question) => DraftQuestion(
    id: question.id,
    text: question.text,
    options: [question.correctAnswer, ...question.incorrectAnswers],
    correctIndex: 0,
  );

  final String? id;
  String text;
  final List<String> options;
  int? correctIndex;

  String? get error => Validators.customQuestion(
    text: text,
    options: options,
    correctIndex: correctIndex,
  );

  TriviaQuestion toQuestion() {
    final correct = options[correctIndex!].trim();
    return TriviaQuestion.create(
      id: id,
      text: text.trim(),
      correctAnswer: correct,
      incorrectAnswers: [
        for (var i = 0; i < 4; i++)
          if (i != correctIndex) options[i].trim(),
      ],
      category: 'Custom pack',
    );
  }
}

/// Create or edit one pack.
class PackEditorViewModel extends ChangeNotifier {
  PackEditorViewModel({
    required PackRepository packs,
    required PlayerProfile owner,
    QuestionPack? existing,
  }) : _packs = packs,
       _owner = owner,
       _existing = existing,
       title = existing?.title ?? '',
       description = existing?.description ?? '',
       questions = existing == null
           ? [DraftQuestion()]
           : existing.questions.map(DraftQuestion.from).toList();

  final PackRepository _packs;
  final PlayerProfile _owner;
  final QuestionPack? _existing;

  String title;
  String description;
  final List<DraftQuestion> questions;
  bool _saving = false;
  String? _error;

  bool get isNew => _existing == null;
  bool get saving => _saving;
  String? get error => _error;

  void addQuestion() {
    questions.add(DraftQuestion());
    notifyListeners();
  }

  void removeQuestion(int index) {
    if (questions.length <= 1) return;
    questions.removeAt(index);
    notifyListeners();
  }

  void setCorrect(int question, int option) {
    questions[question].correctIndex = option;
    notifyListeners();
  }

  /// Checks the whole pack; returns the first problem, or null.
  String? validate() {
    if (title.trim().length < 3) return 'Give the pack a title (3+ characters)';
    for (var i = 0; i < questions.length; i++) {
      final error = questions[i].error;
      if (error != null) return 'Question ${i + 1}: $error';
    }
    return null;
  }

  Future<QuestionPack?> save() async {
    _error = validate();
    if (_error != null) {
      notifyListeners();
      return null;
    }
    _saving = true;
    notifyListeners();
    try {
      final pack = QuestionPack(
        id: _existing?.id ?? _packs.newId(),
        ownerId: _existing?.ownerId ?? _owner.id,
        ownerNickname: _existing?.ownerNickname ?? _owner.nickname,
        title: title.trim(),
        description: description.trim(),
        shareCode: _existing?.shareCode,
        updatedAt: DateTime.now(),
        questions: [for (final draft in questions) draft.toQuestion()],
      );
      return await _packs.save(pack);
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
