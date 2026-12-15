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

  final String text;
  final List<String> answers;
  final String correctAnswer;
  final String category;
  final String difficulty;
}
