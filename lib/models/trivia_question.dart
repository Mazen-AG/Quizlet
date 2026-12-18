class TriviaQuestion {
  const TriviaQuestion({
    required this.text,
    required this.answers,
    required this.correctAnswer,
    this.category = '',
    this.difficulty = '',
  });

  factory TriviaQuestion.fromJson(Map<String, dynamic> json) {
    final correct = Uri.decodeComponent(json['correct_answer'] as String);
    final answers = [
      correct,
      ...((json['incorrect_answers'] as List).cast<String>()).map(
        Uri.decodeComponent,
      ),
    ];
    answers.shuffle();
    return TriviaQuestion(
      text: Uri.decodeComponent(json['question'] as String),
      answers: List.unmodifiable(answers),
      correctAnswer: correct,
      category: Uri.decodeComponent(json['category'] as String),
      difficulty: Uri.decodeComponent(json['difficulty'] as String),
    );
  }

  factory TriviaQuestion.fromSharedJson(Object? json) {
    if (json is Map) {
      final text = json['text'];
      final options = json['answers'];
      final index = json['correctIndex'];
      if (text is String &&
          text.trim().isNotEmpty &&
          options is List &&
          options.length == 4 &&
          options.every(
            (answer) => answer is String && answer.trim().isNotEmpty,
          ) &&
          index is int &&
          index >= 0 &&
          index < options.length) {
        final answers = List<String>.unmodifiable(options);
        if (answers
                .map((answer) => answer.trim().toLowerCase())
                .toSet()
                .length ==
            4) {
          return TriviaQuestion(
            text: text,
            answers: answers,
            correctAnswer: answers[index],
          );
        }
      }
    }
    throw const FormatException('Invalid shared question.');
  }

  Map<String, Object> toSharedJson() => {
    'text': text,
    'answers': answers,
    'correctIndex': answers.indexOf(correctAnswer),
  };

  final String text;
  final List<String> answers;
  final String correctAnswer;
  final String category;
  final String difficulty;
}
