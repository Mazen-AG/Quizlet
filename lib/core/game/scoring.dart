/// Points for one answer.
///
/// * A correct answer is worth [basePoints].
/// * Time bonus: [bonusPerSecond] for every second left on the timer.
/// * Streak bonus: the total is multiplied by 1.5 from the 3rd correct
///   answer in a row and by 2 from the 5th.
/// * Wrong, skipped and timed-out answers score 0 and end the streak.
class Scoring {
  const Scoring({
    this.basePoints = 100,
    this.bonusPerSecond = 5,
    this.secondsPerQuestion = 20,
  });

  final int basePoints;
  final int bonusPerSecond;
  final int secondsPerQuestion;

  /// [streak] counts this answer, so the first correct answer is streak 1.
  int pointsFor({
    required bool correct,
    required int secondsLeft,
    required int streak,
  }) {
    if (!correct) return 0;
    final seconds = secondsLeft.clamp(0, secondsPerQuestion);
    final raw = basePoints + seconds * bonusPerSecond;
    return (raw * multiplierFor(streak)).round();
  }

  static double multiplierFor(int streak) {
    if (streak >= 5) return 2;
    if (streak >= 3) return 1.5;
    return 1;
  }
}
