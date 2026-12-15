/// Input validation shared by forms and view-models. Each function returns
/// an error message, or null when the value is valid.
class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _nickname = RegExp(r'^[A-Za-z0-9_ .-]+$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email is required';
    return _email.hasMatch(text) ? null : 'Enter a valid email';
  }

  static String? password(String? value) {
    if (value == null || value.length < 8) return 'At least 8 characters';
    return null;
  }

  /// Nicknames are 3–15 characters. Uniqueness is checked online.
  static String? nickname(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 3 || text.length > 15) return 'Use 3 to 15 characters';
    if (!_nickname.hasMatch(text)) {
      return 'Use letters, numbers, spaces, dots, dashes or underscores';
    }
    return null;
  }

  static String? questionCount(int? value) {
    if (value == null || value < 5 || value > 50) {
      return 'Choose between 5 and 50 questions';
    }
    return null;
  }

  /// Pass-and-play names must be filled in and different from each other.
  static String? playerName(String? value, Iterable<String> allNames) {
    final name = value?.trim().toLowerCase() ?? '';
    if (name.isEmpty) return 'Enter a player name';
    if (name.length > 15) return 'Use at most 15 characters';
    final same = allNames.where((other) => other.trim().toLowerCase() == name);
    return same.length > 1 ? 'Use a different name' : null;
  }

  /// A custom question needs text, four different non-empty options and
  /// exactly one correct answer.
  static String? customQuestion({
    required String text,
    required List<String> options,
    required int? correctIndex,
  }) {
    if (text.trim().isEmpty) return 'Write the question';
    if (options.length != 4) return 'Give exactly four options';
    final trimmed = options.map((option) => option.trim()).toList();
    if (trimmed.any((option) => option.isEmpty)) {
      return 'Fill in all four options';
    }
    if (trimmed.map((option) => option.toLowerCase()).toSet().length != 4) {
      return 'The four options must be different';
    }
    if (correctIndex == null || correctIndex < 0 || correctIndex > 3) {
      return 'Mark the one correct answer';
    }
    return null;
  }
}
