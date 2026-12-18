import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/local/daily_progress.dart';
import 'package:quizlet/core/leaderboard_week.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  group('DailyProgress (home screen streak)', () {
    final today = DateTime(2026, 12, 16, 15);

    test('dateKey uses the calendar day', () {
      expect(DailyProgress.dateKey(today), '2026-12-16');
    });

    test('a streak played today is kept', () {
      const progress = DailyProgress('2026-12-16', 4);
      expect(progress.playedToday(today), isTrue);
      expect(progress.atRisk(today), isFalse);
      expect(progress.streak(today), 4);
    });

    test('a streak last played yesterday is about to end', () {
      const progress = DailyProgress('2026-12-15', 3);
      expect(progress.playedToday(today), isFalse);
      expect(progress.atRisk(today), isTrue);
      expect(progress.streak(today), 3);
    });

    test('a streak with a missed day is lost', () {
      const progress = DailyProgress('2026-12-14', 9);
      expect(progress.atRisk(today), isFalse);
      expect(progress.streak(today), 0);
    });

    test('a new player has no streak', () {
      const progress = DailyProgress(null, 0);
      expect(progress.streak(today), 0);
      expect(progress.atRisk(today), isFalse);
    });
  });

  group('DailyProgressStore', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('playing on consecutive days grows the streak', () async {
      final store = DailyProgressStore();
      await store.record('u1', DateTime(2026, 12, 14));
      await store.record('u1', DateTime(2026, 12, 15));
      await store.record('u1', DateTime(2026, 12, 16));

      final progress = await store.load('u1');
      expect(progress.days, 3);
      expect(progress.lastDay, '2026-12-16');
    });

    test('playing twice on the same day counts once', () async {
      final store = DailyProgressStore();
      await store.record('u1', DateTime(2026, 12, 16, 9));
      await store.record('u1', DateTime(2026, 12, 16, 21));

      expect((await store.load('u1')).days, 1);
    });

    test('missing a day starts the streak again', () async {
      final store = DailyProgressStore();
      await store.record('u1', DateTime(2026, 12, 10));
      await store.record('u1', DateTime(2026, 12, 11));
      await store.record('u1', DateTime(2026, 12, 16));

      expect((await store.load('u1')).days, 1);
    });

    test('each account has its own streak', () async {
      final store = DailyProgressStore();
      await store.record('u1', DateTime(2026, 12, 16));

      expect((await store.load('u2')).days, 0);
    });
  });

  group('Weekly leaderboard week (Cairo time)', () {
    test('a Wednesday belongs to the week starting that Monday', () {
      expect(leaderboardWeek(DateTime.utc(2026, 12, 16, 10)), '2026-12-14');
    });

    test('Monday 00:30 in Cairo is already the new week', () {
      // 22:30 UTC on Sunday is 00:30 on Monday in Cairo (UTC+2).
      expect(leaderboardWeek(DateTime.utc(2026, 12, 20, 22, 30)), '2026-12-21');
    });

    test('Sunday evening in Cairo is still the old week', () {
      expect(leaderboardWeek(DateTime.utc(2026, 12, 20, 20)), '2026-12-14');
    });

    test('the next week starts within seven days', () {
      final wait = untilNextWeek(DateTime.utc(2026, 12, 16, 10));
      expect(wait, greaterThan(Duration.zero));
      expect(wait, lessThanOrEqualTo(const Duration(days: 7)));
    });
  });
}
