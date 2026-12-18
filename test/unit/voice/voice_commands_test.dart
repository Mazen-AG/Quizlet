import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/models/match_result.dart';
import 'package:quizlet/models/trivia_question.dart';
import 'package:quizlet/core/voice_commands.dart';

void main() {
  const options = ['Mars', 'Jupiter', 'Venus', 'Earth'];

  group('parseVoiceAnswer', () {
    final cases = <String, int>{
      'A': 0,
      'b': 1,
      'C.': 2,
      'option B': 1,
      'Option d please': 3,
      'answer c': 2,
      'letter A': 0,
      'bee': 1,
      'see': 2,
      'dee': 3,
      'the second one': 1,
      'number 3': 2,
      'four': 3,
      'go for b': 1,
      'Jupiter': 1,
      'jupiter!': 1,
      'I think it is Venus': 2,
      'my answer is earth': 3,
    };
    cases.forEach((spoken, index) {
      test('"$spoken" selects option ${answerLetter(index)}', () {
        expect(parseVoiceAnswer(spoken, options), index);
      });
    });

    test('returns null for words that are not an answer', () {
      expect(parseVoiceAnswer('', options), isNull);
      expect(parseVoiceAnswer('hello there friend', options), isNull);
      expect(parseVoiceAnswer('Saturn', options), isNull);
    });

    test('prefers the exact answer text over a letter', () {
      const letters = ['B', 'A', 'D', 'C'];
      expect(parseVoiceAnswer('A', letters), 1);
    });

    test('prefers the longest answer that was said', () {
      const similar = ['New York', 'York', 'Paris', 'Rome'];
      expect(parseVoiceAnswer('it is new york', similar), 0);
    });

    test('ignores letters beyond the number of options', () {
      expect(parseVoiceAnswer('d', ['True', 'False']), isNull);
    });
  });

  group('questionScript (read aloud)', () {
    const question = TriviaQuestion(
      text: 'Which planet is the largest?',
      answers: options,
      correctAnswer: 'Jupiter',
    );

    test('reads the question and all four options with letters', () {
      expect(
        questionScript(question, number: 2),
        'Question 2. Which planet is the largest? Option A: Mars. '
        'Option B: Jupiter. Option C: Venus. Option D: Earth.',
      );
    });

    test('skips options removed by 50/50', () {
      final script = questionScript(question, hidden: {'Mars', 'Earth'});
      expect(script, isNot(contains('Mars')));
      expect(script, isNot(contains('Earth')));
      expect(script, contains('Option B: Jupiter.'));
      expect(script, contains('Option C: Venus.'));
    });
  });

  group('matchVoiceCommand', () {
    const commands = {
      'solo': ['solo', 'play'],
      'passAndPlay': ['pass and play'],
      'packs': ['question packs', 'packs'],
    };

    test('finds a command inside a sentence', () {
      expect(matchVoiceCommand('open question packs please', commands), 'packs');
    });

    test('checks longer phrases first', () {
      expect(matchVoiceCommand('pass and play', commands), 'passAndPlay');
      expect(matchVoiceCommand('play', commands), 'solo');
    });

    test('matches whole words only', () {
      expect(matchVoiceCommand('display', commands), isNull);
    });

    test('ignores case and punctuation', () {
      expect(matchVoiceCommand('SOLO!', commands), 'solo');
    });

    test('returns null when nothing matches', () {
      expect(matchVoiceCommand('weather today', commands), isNull);
    });
  });

  test('resultScript reads the final score and accuracy', () {
    final result = MatchResult(
      playedAt: DateTime(2026),
      category: 'Science',
      difficulty: 'Easy',
      isSample: false,
      players: const [MatchPlayer(name: 'You', score: 42)],
      answers: const [
        MatchAnswer(
          playerIndex: 0,
          question: 'Q',
          selectedAnswer: 'A',
          correctAnswer: 'A',
          outcome: AnswerOutcome.correct,
          seconds: 3,
        ),
      ],
    );

    expect(
      resultScript(result),
      'Final score: 42 points. 1 of 1 answers correct.',
    );
  });
}
