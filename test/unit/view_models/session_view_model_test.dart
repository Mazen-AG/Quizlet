import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/data/local/player_store.dart';
import 'package:quizlet/view_models/profile_view_model.dart';
import 'package:quizlet/view_models/score_sync_controller.dart';
import 'package:quizlet/view_models/session_view_model.dart';

class MockProfileViewModel extends Mock implements ProfileViewModel {}

class MockScoreSync extends Mock implements ScoreSyncController {}

class MockUser extends Mock implements User {}

MockUser user(String uid, {bool anonymous = false}) {
  final created = MockUser();
  when(() => created.uid).thenReturn(uid);
  when(() => created.isAnonymous).thenReturn(anonymous);
  when(() => created.email).thenReturn(anonymous ? null : '$uid@example.com');
  return created;
}

void main() {
  late MockProfileViewModel profile;
  late MockScoreSync sync;
  late StreamController<User?> users;

  setUpAll(() => registerFallbackValue(const LocalPlayer(uid: 'x', isGuest: true)));

  setUp(() {
    profile = MockProfileViewModel();
    sync = MockScoreSync();
    users = StreamController<User?>();
    when(() => profile.setPlayer(any())).thenAnswer((_) async {});
    when(() => profile.setPlayer(null)).thenAnswer((_) async {});
  });

  // Not awaited: closing a stream nobody listened to never finishes.
  tearDown(() => unawaited(users.close()));

  SessionViewModel model({Future<void> Function()? openDatabase}) =>
      SessionViewModel(
        profile: profile,
        sync: sync,
        openDatabase: openDatabase ?? () async {},
        initializeFirebase: () async {},
        userChanges: () => users.stream,
      );

  test('sets up the profile and score sync for a signed-in player', () async {
    final session = model().watch();
    final me = user('me');
    users.add(me);

    expect(await session.first, me);
    final player =
        verify(() => profile.setPlayer(captureAny())).captured.single
            as LocalPlayer;
    expect(player.uid, 'me');
    expect(player.isGuest, isFalse);
    expect(player.email, 'me@example.com');
    verify(() => sync.setOwner('me')).called(1);
  });

  test('a guest has a profile but no scores to sync', () async {
    final session = model().watch();
    users.add(user('guest', anonymous: true));

    await session.first;

    final player =
        verify(() => profile.setPlayer(captureAny())).captured.single
            as LocalPlayer;
    expect(player.isGuest, isTrue);
    verify(() => sync.setOwner(null)).called(1);
  });

  test('signing out clears the profile', () async {
    final session = model().watch();
    users.add(null);

    expect(await session.first, isNull);
    verify(() => profile.setPlayer(null)).called(1);
    verify(() => sync.setOwner(null)).called(1);
  });

  test('reports saved data that cannot be opened', () async {
    final session = model(
      openDatabase: () async => throw StateError('wrong key'),
    ).watch();

    await expectLater(session.first, throwsA(isA<LocalDataUnavailable>()));
  });

  test('stops updating after it is closed', () async {
    final session = model();
    final events = <User?>[];
    final subscription = session.watch().listen(events.add);
    await Future<void>.delayed(Duration.zero);

    session.close();
    users.add(user('me'));
    await Future<void>.delayed(Duration.zero);

    expect(events, isEmpty);
    verifyNever(() => sync.setOwner(any()));
    await subscription.cancel();
  });

  test('explains each start-up problem', () {
    expect(
      SessionViewModel.errorMessage(const LocalDataUnavailable()),
      'Could not open saved data.',
    );
    expect(
      SessionViewModel.errorMessage(Exception('no network')),
      'Could not connect to Firebase.',
    );
  });
}
