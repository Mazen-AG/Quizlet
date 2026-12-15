import 'dart:math';

/// The 50/50 lifeline: returns the two wrong answers to hide. It never
/// removes the correct answer.
List<String> fiftyFifty(
  List<String> answers,
  String correctAnswer, {
  Random? random,
}) {
  final wrong = answers.where((answer) => answer != correctAnswer).toList()
    ..shuffle(random);
  return wrong.take(2).toList();
}
