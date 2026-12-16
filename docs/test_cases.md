# Test cases

Generated from the test files. Run them all with `scripts/run_all_tests.sh` (Linux/macOS) or `scripts\run_all_tests.cmd` (Windows); see `scripts/README.md`.

143 test cases are listed (a few run once per input, so `flutter test` reports more). Fill in the Result column from the auto-test logs for the scoreboard in the project document.

## Unit: `test/unit/api/trivia_api_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 1 | TriviaApi.fetchCategories | parses categories and skips invalid entries | |
| 2 | TriviaApi.fetchCategories | loads the list once and reuses it | |
| 3 | TriviaApi.fetchCategories | tries again after a failed load | |
| 4 | TriviaApi.fetchQuestions | requests encoded multiple-choice questions with the filters | |
| 5 | TriviaApi.fetchQuestions | leaves out difficulty and category when any is chosen | |
| 6 | TriviaApi.fetchQuestions | uses the category id chosen from the API list | |
| 7 | TriviaApi.fetchQuestions | throws a clear message for API response code 1 | |
| 8 | TriviaApi.fetchQuestions | throws when the API returns no questions | |
| 9 | TriviaApi.fetchQuestions | maps a server error to a TriviaException that allows the cache | |

## Unit: `test/unit/api/trivia_client_interceptors_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 10 | - | creates one client with four interceptors and JSON headers | |
| 11 | Token interceptor | requests a session token and adds it to question requests | |
| 12 | Token interceptor | reuses the token for the next question request | |
| 13 | Token interceptor | does not add a token to category requests | |
| 14 | Token interceptor | recovers from an expired token (response code 3 / 4) | |
| 15 | Token interceptor | gives up after one refresh if the new token also fails | |
| 16 | Error-mapping interceptor | turns API response code 1 into a clear TriviaException | |
| 17 | Error-mapping interceptor | turns a 404 into an app exception | |
| 18 | Retry interceptor | retries a server error and returns the later success | |
| 19 | Retry interceptor | retries API rate-limit code 5 and spaces the requests out | |
| 20 | Retry interceptor | does not retry a client error such as 404 | |
| 21 | Retry interceptor | stops after two retries | |

## Unit: `test/unit/api/trivia_exception_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 22 | TriviaException.forResponseCode (API codes to messages) | code 0 and a missing code are not errors | |
| 23 | TriviaException.forResponseCode (API codes to messages) | code 1: not enough questions | |
| 24 | TriviaException.forResponseCode (API codes to messages) | code 2: invalid parameter | |
| 25 | TriviaException.forResponseCode (API codes to messages) | codes 3 and 4: token problems | |
| 26 | TriviaException.forResponseCode (API codes to messages) | code 5: rate limit | |
| 27 | TriviaException.forResponseCode (API codes to messages) | unknown codes get a general message | |
| 28 | TriviaException.forResponseCode (API codes to messages) | API errors do not fall back to the offline cache | |
| 29 | TriviaException.fromDio (Dio errors to messages) | timeouts say so and allow cached questions | |
| 30 | TriviaException.fromDio (Dio errors to messages) | no connection allows cached questions | |
| 31 | TriviaException.fromDio (Dio errors to messages) | HTTP 429 becomes the rate-limit message | |
| 32 | TriviaException.fromDio (Dio errors to messages) | a server error allows cached questions | |
| 33 | TriviaException.fromDio (Dio errors to messages) | an API code inside an error response is used | |
| 34 | TriviaException.fromDio (Dio errors to messages) | keeps a TriviaException that an interceptor already made | |

## Unit: `test/unit/core/daily_progress_and_week_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 35 | DailyProgress (home screen streak) | dateKey uses the calendar day | |
| 36 | DailyProgress (home screen streak) | a streak played today is kept | |
| 37 | DailyProgress (home screen streak) | a streak last played yesterday is about to end | |
| 38 | DailyProgress (home screen streak) | a streak with a missed day is lost | |
| 39 | DailyProgress (home screen streak) | a new player has no streak | |
| 40 | DailyProgressStore | playing on consecutive days grows the streak | |
| 41 | DailyProgressStore | playing twice on the same day counts once | |
| 42 | DailyProgressStore | missing a day starts the streak again | |
| 43 | DailyProgressStore | each account has its own streak | |
| 44 | Weekly leaderboard week (Cairo time) | a Wednesday belongs to the week starting that Monday | |
| 45 | Weekly leaderboard week (Cairo time) | Monday 00:30 in Cairo is already the new week | |
| 46 | Weekly leaderboard week (Cairo time) | Sunday evening in Cairo is still the old week | |
| 47 | Weekly leaderboard week (Cairo time) | the next week starts within seven days | |

## Unit: `test/unit/core/game_engine_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 48 | Scoring with time bonus and streaks | a wrong answer scores nothing, even with time left | |
| 49 | Scoring with time bonus and streaks | a correct answer scores base points plus seconds left | |
| 50 | Scoring with time bonus and streaks | a faster answer scores more than a slower one | |
| 51 | Scoring with time bonus and streaks | negative seconds never reduce the score | |
| 52 | Scoring with time bonus and streaks | the first correct answer has no streak bonus | |
| 53 | Scoring with time bonus and streaks | each extra answer in a row adds the streak step | |
| 54 | Scoring with time bonus and streaks | the streak bonus is capped | |
| 55 | StreakTracker | counts correct answers in a row and resets on a miss | |
| 56 | StreakTracker | keeps a separate streak for each pass-and-play player | |
| 57 | 50/50 lifeline | always removes exactly two wrong answers | |
| 58 | 50/50 lifeline | leaves the correct answer and one wrong answer | |
| 59 | 50/50 lifeline | does not change the question | |
| 60 | Game states (setup -> playing -> finished) | a new round starts in setup | |
| 61 | Game states (setup -> playing -> finished) | moves from setup to playing to finished | |
| 62 | Game states (setup -> playing -> finished) | cannot finish a round that has not started | |
| 63 | Game states (setup -> playing -> finished) | cannot start a round twice | |
| 64 | Game states (setup -> playing -> finished) | cannot restart or finish again after finishing | |
| 65 | Challenge result comparison | waits until both players have a score | |
| 66 | Challenge result comparison | a higher score wins | |
| 67 | Challenge result comparison | equal scores are a tie, including zero | |
| 68 | Challenge result comparison | labels match the challenge screen text | |

## Unit: `test/unit/models/trivia_question_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 69 | TriviaQuestion.fromJson (API response decoding) | decodes url3986-encoded question, answers and category | |
| 70 | TriviaQuestion.fromJson (API response decoding) | keeps the correct answer and all three wrong answers | |
| 71 | TriviaQuestion.fromJson (API response decoding) | answers cannot be changed after decoding | |
| 72 | TriviaQuestion.fromJson (API response decoding) | decodes special characters such as & and accents | |
| 73 | TriviaQuestion.fromJson (API response decoding) | fails on a malformed response | |
| 74 | TriviaQuestion shared JSON (custom packs and challenges) | round-trips through toSharedJson and fromSharedJson | |
| 75 | TriviaQuestion shared JSON (custom packs and challenges) | accepts a valid question | |
| 76 | TriviaQuestion shared JSON (custom packs and challenges) | rejects <invalid case> | |
| 77 | TriviaQuestion shared JSON (custom packs and challenges) | rejects something that is not a map | |

## Unit: `test/unit/repositories/trivia_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 78 | loadRound | returns online questions and caches them for offline play | |
| 79 | loadRound | still returns online questions if caching fails | |
| 80 | loadRound | plays cached questions when the API cannot be reached | |
| 81 | loadRound | explains when there are not enough cached questions | |
| 82 | loadRound | shows API errors that the cache cannot fix | |
| 83 | loadCategories | returns API categories and saves them | |
| 84 | loadCategories | uses saved categories when offline | |
| 85 | loadCategories | fails when offline with nothing saved | |
| 86 | loadCategories | markShown records the question in the cache | |

## Unit: `test/unit/validation/validation_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 87 | Nickname validation (3–15 characters) | accepts names of 3 and 15 characters | |
| 88 | Nickname validation (3–15 characters) | rejects names that are too short or too long | |
| 89 | Nickname validation (3–15 characters) | ignores spaces around the name | |
| 90 | Nickname validation (3–15 characters) | counts characters, not bytes | |
| 91 | Nickname validation (3–15 characters) | rejects slashes and control characters | |
| 92 | Email validation | accepts a normal address | |
| 93 | Email validation | rejects empty and malformed addresses | |
| 94 | Question pack validation (5–50 questions, title) | rejects an empty title | |
| 95 | Question pack validation (5–50 questions, title) | rejects fewer than 5 questions | |
| 96 | Question pack validation (5–50 questions, title) | rejects more than 50 questions | |

## Unit: `test/unit/view_models/app_settings_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 97 | - | uses the system theme and no notifications on first launch | |
| 98 | - | saves the theme and restores it on the next launch | |
| 99 | - | saves notification choices | |

## Unit: `test/unit/view_models/leaderboard_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 100 | - | loads the global ranking when created | |
| 101 | - | switches to the weekly ranking | |
| 102 | - | reports a failed load | |
| 103 | - | notifies listeners while loading and when done | |
| 104 | - | reloads after queued scores finish uploading | |
| 105 | - | does nothing for a guest without an account | |
| 106 | - | stops listening to uploads when disposed | |

## Unit: `test/unit/view_models/profile_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 107 | setPlayer | opens a guest without listening to the cloud profile | |
| 108 | setPlayer | loads the saved nickname of a registered player | |
| 109 | setPlayer | follows nickname changes from the cloud | |
| 110 | setPlayer | keeps the account if the saved profile cannot load | |
| 111 | setPlayer | clears the player on sign-out | |
| 112 | saveNickname | asks a guest to sign in | |
| 113 | saveNickname | rejects an invalid nickname before contacting the cloud | |
| 114 | saveNickname | reports a nickname that is already taken | |
| 115 | saveNickname | saves a free nickname | |
| 116 | saveNickname | reports a failed save | |

## Widget: `test/widget/game_setup_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 117 | - | loads categories from the API repository | |
| 118 | - | offers a retry when categories cannot load | |
| 119 | - | starts a solo round with the default 10 questions | |
| 120 | - | offers 5 to 50 questions | |
| 121 | Pass-and-play names | shows two name fields by default | |
| 122 | Pass-and-play names | requires every name | |
| 123 | Pass-and-play names | rejects the same name twice, ignoring case and spaces | |
| 124 | Pass-and-play names | starts with unique, trimmed names | |
| 125 | Pass-and-play names | keeps typed names when the screen rotates | |

## Widget: `test/widget/question_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 126 | Question screen | shows the question, four options, timer, score and lifelines | |
| 127 | Question screen | a correct answer scores base points plus time left | |
| 128 | Question screen | a wrong answer scores nothing and shows the right one | |
| 129 | Question screen | the countdown runs and ends the question at zero | |
| 130 | Question screen | answers in a row build a streak bonus | |
| 131 | Question screen | 50/50 removes two wrong answers and can be used once | |
| 132 | Question screen | skip moves on without points | |
| 133 | Question screen | pass-and-play gives each player a turn | |
| 134 | Responsive answer layout | phone portrait: answers in one column | |
| 135 | Responsive answer layout | tablet: answers in a 2×2 grid | |
| 136 | Responsive answer layout | phone landscape: answers in a 2×2 grid | |
| 137 | Responsive answer layout | rotating keeps the question, lifelines and timer | |

## Widget: `test/widget/results_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 138 | - | shows the final score, accuracy and time taken | |
| 139 | - | reviews each answer with the correct one | |
| 140 | - | lists every player for pass-and-play | |
| 141 | - | puts the score beside the review on a tablet | |

## Integration: `integration_test/solo_game_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 142 | - | solo game: answer all questions, then the result is saved in history and queued for the leaderboard | |
| 143 | - | pass-and-play game: saved in history but not queued for the leaderboard | |
