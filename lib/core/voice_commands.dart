import '../models/match_result.dart';
import '../models/trivia_question.dart';

/// Pure helpers that turn recognised speech into app actions. They do not
/// use the speech plugins, so they can be unit-tested.

const _letters = ['a', 'b', 'c', 'd'];

/// How speech recognisers often write a spoken letter or number.
const _spokenOptions = <String, int>{
  'a': 0, 'ay': 0, 'eh': 0, 'one': 0, '1': 0, 'first': 0,
  'b': 1, 'be': 1, 'bee': 1, 'two': 1, '2': 1, 'second': 1,
  'c': 2, 'see': 2, 'sea': 2, 'si': 2, 'three': 2, '3': 2, 'third': 2,
  'd': 3, 'dee': 3, 'four': 3, 'for': 3, '4': 3, 'fourth': 3,
};

/// Words that may come before the letter, as in "option B" or "answer C".
const _prefixes = {
  'option', 'answer', 'letter', 'choice', 'number', 'its', 'it', 'is',
  'i', 'choose', 'pick', 'select', 'say', 'go', 'with', 'the', 'final',
};

/// Lower case, no punctuation, single spaces.
String normalizeSpeech(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r"[^\p{L}\p{N}\s]", unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// The index of the answer the player said, or null if it is not clear.
///
/// Accepts a letter ("B", "option B", "answer c", "bee"), a position
/// ("the second one", "number 3") or the answer text itself.
int? parseVoiceAnswer(String spoken, List<String> options) {
  final words = normalizeSpeech(spoken).split(' ')
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return null;

  // 1. The answer text, said exactly.
  final said = words.join(' ');
  for (var i = 0; i < options.length; i++) {
    if (normalizeSpeech(options[i]) == said) return i;
  }

  // 2. A letter or position, optionally after words such as "option".
  final rest = words.where((w) => !_prefixes.contains(w)).toList();
  if (rest.isNotEmpty && rest.length <= 2) {
    // A plain letter wins ("go for B"), then other words, and "one" last
    // because it also ends phrases such as "the second one".
    final ordered = [
      ...rest.where(_letters.contains),
      ...rest.where((w) => !_letters.contains(w) && w != 'one'),
      ...rest.where((w) => w == 'one'),
    ];
    for (final word in ordered) {
      final index = _spokenOptions[word];
      if (index != null && index < options.length) return index;
    }
  }

  // 3. The answer text inside a longer sentence ("I think it's Jupiter").
  int? best;
  var bestLength = 0;
  for (var i = 0; i < options.length; i++) {
    final option = normalizeSpeech(options[i]);
    if (option.length < 2) continue;
    final inside = RegExp(
      '(^| )${RegExp.escape(option)}( |\$)',
    ).hasMatch(said);
    if (inside && option.length > bestLength) {
      best = i;
      bestLength = option.length;
    }
  }
  return best;
}

/// The letter shown in front of an answer, such as "B".
String answerLetter(int index) => _letters[index].toUpperCase();

/// What is read aloud for a question: the question and its options.
/// Options removed by the 50/50 lifeline are left out.
String questionScript(
  TriviaQuestion question, {
  int? number,
  Set<String> hidden = const {},
}) {
  final buffer = StringBuffer();
  if (number != null) buffer.write('Question $number. ');
  buffer.write(question.text.trim());
  if (!question.text.trim().endsWith('?')) buffer.write('.');
  for (var i = 0; i < question.answers.length; i++) {
    final answer = question.answers[i];
    if (hidden.contains(answer)) continue;
    buffer.write(' Option ${answerLetter(i)}: $answer.');
  }
  return buffer.toString();
}

/// What is read aloud on the results screen.
String resultScript(MatchResult result) {
  final correct = result.answers
      .where((answer) => answer.outcome == AnswerOutcome.correct)
      .length;
  final buffer = StringBuffer();
  if (result.players.length == 1) {
    buffer.write('Final score: ${result.players.single.score} points. ');
  } else {
    for (final player in result.players) {
      buffer.write('${player.name}: ${player.score} points. ');
    }
  }
  buffer.write('$correct of ${result.answers.length} answers correct.');
  return buffer.toString();
}

/// Finds which command the player said. [commands] maps an action name to
/// the phrases that trigger it; longer phrases are checked first, so
/// "pass and play" wins over "play".
String? matchVoiceCommand(String spoken, Map<String, List<String>> commands) {
  final said = ' ${normalizeSpeech(spoken)} ';
  final phrases = [
    for (final entry in commands.entries)
      for (final phrase in entry.value)
        (action: entry.key, phrase: normalizeSpeech(phrase)),
  ]..sort((a, b) => b.phrase.length.compareTo(a.phrase.length));
  for (final item in phrases) {
    if (item.phrase.isNotEmpty && said.contains(' ${item.phrase} ')) {
      return item.action;
    }
  }
  return null;
}
