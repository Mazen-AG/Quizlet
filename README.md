# Quiz Arena (CSE431 Major Task – Option 2)

Flutter trivia game: timed rounds from the Open Trivia Database, pass-and-play,
friend challenges, leaderboards and custom question packs. Works offline.

Questions come from the [Open Trivia Database](https://opentdb.com/) under
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

## Milestone 2 contents

* **Navigation to all screens** (`lib/views/routes.dart`): Splash, Login,
  Register, Forgot password, Home, Game Setup, Question, Results & Review,
  Leaderboards & Profile (rankings, challenges, history, stats), Settings,
  Question Packs, Pack editor, Challenge a friend.
* **Dio client** (`lib/core/network/dio_client.dart`) configured from
  `lib/core/config/env.dart` (dev/prod via `--dart-define=ENV=...`) with four
  interceptors:
  1. `LoggingInterceptor` – dev builds only
  2. `TokenInterceptor` – header/token interceptor: requests a session token,
     adds it to every question request, renews it on response code 3 and
     resets it on code 4
  3. `ErrorMappingInterceptor` – Dio errors and API response codes → the
     app's own `AppException` types with friendly messages
  4. `RetryInterceptor` – spaces requests 5 s apart (API rate limit) and
     retries timeouts/5xx/rate-limit answers with exponential backoff
* **Firebase**: Authentication (email/password, password reset, anonymous
  guest) and Cloud Firestore (players, nicknames, scores, global and weekly
  leaderboards, challenges, shared packs). Spark plan only, no Cloud Functions.
* **SQLite** (`lib/core/database/app_database.dart`) encrypted with SQLCipher;
  tables `players, categories, cached_questions, question_packs,
  pack_questions, matches, match_answers, pending_scores` with foreign keys
  and indexes. The key lives in the Android Keystore; the database is closed
  whenever the app goes to the background.
* **Offline queue** (`lib/core/sync/sync_service.dart`): results are saved
  with the match in one transaction and uploaded by the app when the
  connection returns.
* **State management**: Provider. **Architecture**: MVVM
  (views → view-models → repositories → API / Firebase / SQLite sources).

## Conflict strategy

| Conflict | Rule | Where |
|----------|------|-------|
| Score upload retried after a lost connection | The match id (UUID made on the device) is the Firestore document id in `scores`; the transaction skips it if it exists, so it is never counted twice | `FirestoreCloudSource.uploadScore` |
| Same challenge played twice | Only the first completed attempt is stored (transaction refuses a second one); the app also blocks replay locally | `submitChallengeAttempt`, `ChallengeViewModel.accept` |
| Weekly leaderboard | Keep the player's best score of the week | `uploadScore` |
| Shared pack edited on two devices | Last writer wins by `updated_at` | `upsertPack` |
| Offline questions | No cached question repeats until every question in that category has been used | `QuestionCacheDao.takeForOfflinePlay` |

## Setup

Flutter 3.35 (Dart 3.9).

```bash
flutter pub get
flutter run                           # dev environment (default)
flutter run --dart-define=ENV=prod    # prod environment
```

### Firebase (needed for accounts, leaderboards, challenges and sharing)

1. Create a Firebase project (Spark plan). Enable **Authentication → Email/Password**
   and **Anonymous**, and create a **Cloud Firestore** database.
2. Run `flutterfire configure` in this folder (it writes
   `lib/firebase_options.dart` and `android/app/google-services.json`), or
   download `google-services.json` into `android/app/` yourself.
3. Publish the rules in `firestore.rules` (Firestore → Rules).

Without Firebase the app still runs: the login screen offers guest mode and
everything local (games, history, packs, offline play) works.

## Test case scenarios

The test case scenarios for Milestone 2 are listed in
`docs/MS2_test_scenarios.pdf`. The automated tests themselves are part of the
final delivery (Requirement #5).

## Project structure

```
lib/
  core/        config (env), network (Dio + interceptors), database,
               sync (offline queue), game logic, validation, theme
  data/        models, sources (local SQLite DAOs, remote API/Firebase),
               repositories
  viewmodels/  ChangeNotifier view-models (Provider)
  views/       screens and widgets, routes.dart
  app.dart, app_services.dart, main.dart
```
