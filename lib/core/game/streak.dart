/// Current daily streak: consecutive days with a finished game, counting
/// back from today (or from yesterday, if the player has not played yet
/// today, so the streak is still alive until midnight).
int currentStreak(List<DateTime> playedDays, DateTime today) {
  final days = {
    for (final day in playedDays) DateTime(day.year, day.month, day.day),
  };
  var cursor = DateTime(today.year, today.month, today.day);
  if (!days.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return streak;
}
