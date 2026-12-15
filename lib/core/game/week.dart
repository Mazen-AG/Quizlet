/// ISO-8601 week id such as `2026-W51`, used to key the weekly leaderboard.
/// Weeks start on Monday; week 1 is the week with the year's first Thursday.
String isoWeekId(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  // Move to the Thursday of this week; its year is the ISO year.
  final thursday = day.add(Duration(days: DateTime.thursday - day.weekday));
  final firstDay = DateTime.utc(thursday.year, 1, 1);
  final week = (thursday.difference(firstDay).inDays ~/ 7) + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}
