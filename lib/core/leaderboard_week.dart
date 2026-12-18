import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

final _cairo = _loadCairo();

tz.Location _loadCairo() {
  data.initializeTimeZones();
  return tz.getLocation('Africa/Cairo');
}

// Use Cairo's calendar even if the phone or the saved match uses another zone.
String leaderboardWeek(DateTime time) {
  final day = tz.TZDateTime.from(time, _cairo);
  final monday = tz.TZDateTime(
    _cairo,
    day.year,
    day.month,
    day.day - day.weekday + 1,
  );
  return monday.toIso8601String().split('T').first;
}

Duration untilNextWeek(DateTime now) {
  final day = tz.TZDateTime.from(now, _cairo);
  final next = tz.TZDateTime(
    _cairo,
    day.year,
    day.month,
    day.day - day.weekday + 8,
  );
  return next.difference(now);
}
