# Test cases

Generated from the test files. Run them all with `scripts/run_all_tests.sh` (Linux/macOS) or `scripts\run_all_tests.cmd` (Windows); see `scripts/README.md`.

332 test cases are listed (some run once per input, so `flutter test` reports more). Fill in the Result column from the auto-test logs for the scoreboard in the project document.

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

## Unit: `test/unit/core/quiz_database_lifecycle_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 69 | - | schedules closing when the app goes to the background | |
| 70 | - | coming back before the delay keeps the database open | |
| 71 | - | closes after the delay in the background | |

## Unit: `test/unit/models/trivia_question_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 72 | TriviaQuestion.fromJson (API response decoding) | decodes url3986-encoded question, answers and category | |
| 73 | TriviaQuestion.fromJson (API response decoding) | keeps the correct answer and all three wrong answers | |
| 74 | TriviaQuestion.fromJson (API response decoding) | answers cannot be changed after decoding | |
| 75 | TriviaQuestion.fromJson (API response decoding) | decodes special characters such as & and accents | |
| 76 | TriviaQuestion.fromJson (API response decoding) | fails on a malformed response | |
| 77 | TriviaQuestion shared JSON (custom packs and challenges) | round-trips through toSharedJson and fromSharedJson | |
| 78 | TriviaQuestion shared JSON (custom packs and challenges) | accepts a valid question | |
| 79 | TriviaQuestion shared JSON (custom packs and challenges) | rejects <each invalid case> | |
| 80 | TriviaQuestion shared JSON (custom packs and challenges) | rejects something that is not a map | |

## Unit: `test/unit/repositories/challenge_store_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 81 | isFriendCode | accepts a Firebase user id | |
| 82 | isFriendCode | rejects short codes and symbols | |
| 83 | send | saves the exact question set for the friend | |
| 84 | send | rejects challenging yourself | |
| 85 | send | rejects a friend code nobody has enabled | |
| 86 | send | rejects a round with fewer questions than chosen | |
| 87 | - | loadInbox lists sent and received challenges, newest first | |
| 88 | loadQuestions | returns the stored questions | |
| 89 | loadQuestions | rejects a challenge with too few questions | |
| 90 | - | loadScores reads each player’s attempt | |

## Unit: `test/unit/repositories/firestore_score_store_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 91 | solo scores | adds the points to the global and weekly leaderboards | |
| 92 | solo scores | adds up the global total of several matches | |
| 93 | solo scores | a retried upload of the same match does not count twice | |
| 94 | solo scores | keeps the best weekly score, not the latest | |
| 95 | challenge attempts | saves the attempt without touching the leaderboards | |
| 96 | challenge attempts | only the first completed attempt counts | |
| 97 | challenge attempts | an earlier attempt uploaded late replaces a later one | |
| 98 | challenge attempts | rejects a player who is not part of the challenge | |
| 99 | challenge attempts | rejects a challenge that does not exist | |
| 100 | - | stores the completion time as a timestamp | |

## Unit: `test/unit/repositories/leaderboard_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 101 | - | ranks the global leaderboard from the highest score | |
| 102 | - | players with the same score share a rank | |
| 103 | - | shows "Player" when someone has no nickname | |
| 104 | - | adds your own rank when you are outside the top ten | |
| 105 | - | reads only this week for the weekly ranking | |

## Unit: `test/unit/repositories/player_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 106 | open | uses the nickname saved on the phone | |
| 107 | open | saves a new player without a nickname | |
| 108 | reserveNickname | claims a free nickname | |
| 109 | reserveNickname | refuses a nickname another player has, ignoring case | |
| 110 | reserveNickname | releases the old nickname when renaming | |
| 111 | reserveNickname | allows changing only the capitals of your own name | |
| 112 | - | watchProfile follows nickname changes and saves them | |

## Unit: `test/unit/repositories/shared_question_pack_store_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 113 | - | a published pack can be fetched with its code | |
| 114 | - | saves the owner with the shared pack | |
| 115 | - | rejects a code with the wrong format | |
| 116 | - | explains when no pack has the code | |
| 117 | - | rejects a shared pack with an invalid question | |

## Unit: `test/unit/repositories/trivia_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 118 | loadRound | returns online questions and caches them for offline play | |
| 119 | loadRound | still returns online questions if caching fails | |
| 120 | loadRound | plays cached questions when the API cannot be reached | |
| 121 | loadRound | explains when there are not enough cached questions | |
| 122 | loadRound | shows API errors that the cache cannot fix | |
| 123 | loadCategories | returns API categories and saves them | |
| 124 | loadCategories | uses saved categories when offline | |
| 125 | loadCategories | fails when offline with nothing saved | |
| 126 | - | markShown records the question in the cache | |

## Unit: `test/unit/validation/validation_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 127 | Nickname validation (3–15 characters) | accepts names of 3 and 15 characters | |
| 128 | Nickname validation (3–15 characters) | rejects names that are too short or too long | |
| 129 | Nickname validation (3–15 characters) | ignores spaces around the name | |
| 130 | Nickname validation (3–15 characters) | counts characters, not bytes | |
| 131 | Nickname validation (3–15 characters) | rejects slashes and control characters | |
| 132 | Email validation | accepts a normal address | |
| 133 | Email validation | rejects empty and malformed addresses | |
| 134 | Question pack validation (5–50 questions, title) | rejects an empty title | |
| 135 | Question pack validation (5–50 questions, title) | rejects fewer than 5 questions | |
| 136 | Question pack validation (5–50 questions, title) | rejects more than 50 questions | |

## Unit: `test/unit/view_models/app_settings_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 137 | - | uses the system theme and no notifications on first launch | |
| 138 | - | saves the theme and restores it on the next launch | |
| 139 | - | saves notification choices | |

## Unit: `test/unit/view_models/challenge_details_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 140 | pending | is false when no attempt is waiting to sync | |
| 141 | pending | is true when this challenge’s score is queued | |
| 142 | pending | ignores queued scores of other rounds | |
| 143 | pending | is checked again when the player comes back from the round | |
| 144 | scoresFor | finds your score and your friend’s as the sender | |
| 145 | scoresFor | works the same for the recipient | |
| 146 | - | outcome compares both scores | |
| 147 | - | loads the challenge, its scores and its questions | |

## Unit: `test/unit/view_models/challenges_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 148 | tabs | shows the received challenges first | |
| 149 | tabs | switches to the sent challenges | |
| 150 | validateFriendCode | rejects your own code | |
| 151 | validateFriendCode | rejects a code with the wrong format | |
| 152 | validateFriendCode | accepts a friend’s code | |
| 153 | - | enableFriendCode lets friends find you | |
| 154 | send | sends the loaded round and switches to the sent tab | |
| 155 | send | explains when the friend code is unknown | |
| 156 | send | shows the API message when questions cannot load | |

## Unit: `test/unit/view_models/game_setup_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 157 | loadCategories | shows the categories from the API | |
| 158 | loadCategories | marks categories that came from the offline cache | |
| 159 | loadCategories | keeps the basic categories when loading fails | |
| 160 | loadCategories | resets a chosen category that no longer exists | |
| 161 | validateName | requires a name | |
| 162 | validateName | rejects the same name twice, ignoring case and spaces | |
| 163 | validateName | ignores the hidden fields of players not playing | |
| 164 | buildSettings | a solo round has no player names | |
| 165 | buildSettings | pass-and-play keeps the trimmed names of the chosen players | |
| 166 | buildSettings | uses the chosen category id and name | |
| 167 | - | offers 5 to 50 questions and 2 to 4 players | |
| 168 | - | notifies the screen when a choice changes | |
| 169 | - | starts in pass-and-play when asked | |

## Unit: `test/unit/view_models/home_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 170 | daily streak | loads the signed-in player’s streak | |
| 171 | daily streak | is empty when nobody is signed in | |
| 172 | daily streak | reloads when the app comes back | |
| 173 | canChallenge | is false without a player | |
| 174 | canChallenge | is false for a guest | |
| 175 | canChallenge | is true for a signed-in account | |
| 176 | parseNotificationPayload | opens the daily challenge | |
| 177 | parseNotificationPayload | opens a friend challenge | |
| 178 | parseNotificationPayload | ignores a notification for another player | |
| 179 | parseNotificationPayload | ignores a friend challenge for a guest | |
| 180 | parseNotificationPayload | ignores a malformed payload or no player | |
| 181 | - | takeNotificationTarget reads and clears the tapped one | |
| 182 | signOut | signs out and clears the notifications | |
| 183 | signOut | reports a failed sign-out | |
| 184 | notification checks | check right away when notifications are supported | |
| 185 | notification checks | do nothing where notifications are not supported | |

## Unit: `test/unit/view_models/leaderboard_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 186 | - | loads the global ranking when created | |
| 187 | - | switches to the weekly ranking | |
| 188 | - | reports a failed load | |
| 189 | - | notifies listeners while loading and when done | |
| 190 | - | reloads after queued scores finish uploading | |
| 191 | - | does nothing for a guest without an account | |
| 192 | - | stops listening to uploads when disposed | |

## Unit: `test/unit/view_models/profile_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 193 | setPlayer | opens a guest without listening to the cloud profile | |
| 194 | setPlayer | loads the saved nickname of a registered player | |
| 195 | setPlayer | follows nickname changes from the cloud | |
| 196 | setPlayer | keeps the account if the saved profile cannot load | |
| 197 | setPlayer | clears the player on sign-out | |
| 198 | saveNickname | asks a guest to sign in | |
| 199 | saveNickname | rejects an invalid nickname before contacting the cloud | |
| 200 | saveNickname | reports a nickname that is already taken | |
| 201 | saveNickname | saves a free nickname | |
| 202 | saveNickname | reports a failed save | |

## Unit: `test/unit/view_models/question_packs_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 203 | - | lists the player’s packs | |
| 204 | - | refresh loads the list again and notifies the screen | |
| 205 | loadPack | returns the saved pack | |
| 206 | loadPack | explains a pack that no longer exists | |
| 207 | run | is busy while the action runs | |
| 208 | run | returns the message of a validation error | |
| 209 | run | returns the message of an ArgumentError | |
| 210 | run | returns the general message for other errors | |
| 211 | run | does not start a second action while one runs | |
| 212 | sharing | publishes the pack and returns its code | |
| 213 | sharing | guests cannot share or import | |
| 214 | sharing | importing saves a copy and refreshes the list | |

## Unit: `test/unit/view_models/question_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 215 | loading | starts at the first question with the full time | |
| 216 | loading | loads an online round from the repository | |
| 217 | loading | marks offline questions as shown so they do not repeat | |
| 218 | loading | shows the API error message | |
| 219 | loading | explains a challenge that cannot load | |
| 220 | loading | plays the sample round after an error | |
| 221 | answering | a correct answer scores base points plus the time left | |
| 222 | answering | a wrong answer scores nothing | |
| 223 | answering | a question can only be answered once | |
| 224 | answering | correct answers in a row build a streak | |
| 225 | answering | tells the screen when a question starts and ends | |
| 226 | lifelines | 50/50 hides two wrong answers and can be used once | |
| 227 | lifelines | skip ends the question without points, once per round | |
| 228 | pass-and-play | players take turns and keep their own scores | |
| 229 | pass-and-play | each player has their own lifelines | |
| 230 | finishing | next returns nothing until the last question | |
| 231 | finishing | returns the result with every answer after the last one | |
| 232 | finishing | a sample round is saved as mixed trivia | |
| 233 | countdown | counts down every second | |
| 234 | countdown | ends the question when the time runs out | |
| 235 | countdown | stops counting once answered | |
| 236 | - | answering before the questions load does nothing | |

## Unit: `test/unit/view_models/results_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 237 | - | works out the summary of the round | |
| 238 | - | does not save a round without an owner | |
| 239 | - | saves the match, starts the score sync and reports it | |
| 240 | - | keeps the challenge id with a challenge round | |
| 241 | - | a question pack round is not synced to the leaderboard | |
| 242 | - | does not sync for a different signed-in player | |
| 243 | - | records the daily challenge streak | |
| 244 | - | a sample round does not count for the daily streak | |
| 245 | - | a failed save can be retried | |

## Unit: `test/unit/voice/voice_commands_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 246 | parseVoiceAnswer | <each spoken answer> selects the right option | |
| 247 | parseVoiceAnswer | returns null for words that are not an answer | |
| 248 | parseVoiceAnswer | prefers the exact answer text over a letter | |
| 249 | parseVoiceAnswer | prefers the longest answer that was said | |
| 250 | parseVoiceAnswer | ignores letters beyond the number of options | |
| 251 | questionScript (read aloud) | reads the question and all four options with letters | |
| 252 | questionScript (read aloud) | skips options removed by 50/50 | |
| 253 | matchVoiceCommand | finds a command inside a sentence | |
| 254 | matchVoiceCommand | checks longer phrases first | |
| 255 | matchVoiceCommand | matches whole words only | |
| 256 | matchVoiceCommand | ignores case and punctuation | |
| 257 | matchVoiceCommand | returns null when nothing matches | |
| 258 | - | resultScript reads the final score and accuracy | |

## Widget: `test/widget/accuracy_chart_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 259 | AccuracyStats | adds up the overall accuracy | |
| 260 | AccuracyStats | an empty history has no accuracy | |
| 261 | AccuracyStats | a point gives its ratio and percent | |
| 262 | Accuracy charts on the profile | loads the player's statistics | |
| 263 | Accuracy charts on the profile | shows overall accuracy and a bar per category | |
| 264 | Accuracy charts on the profile | describes the charts for screen readers | |
| 265 | Accuracy charts on the profile | puts the two charts side by side on a tablet | |
| 266 | Accuracy charts on the profile | invites a new player to play first | |
| 267 | Accuracy charts on the profile | offers a retry when loading fails | |

## Widget: `test/widget/challenges_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 268 | - | says when no challenges were received | |
| 269 | - | lists received challenges and switches to sent ones | |
| 270 | - | checks the friend code before continuing | |

## Widget: `test/widget/game_setup_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 271 | - | loads categories from the API repository | |
| 272 | - | offers a retry when categories cannot load | |
| 273 | - | starts a solo round with the default 10 questions | |
| 274 | - | offers 5 to 50 questions | |
| 275 | Pass-and-play names | shows two name fields by default | |
| 276 | Pass-and-play names | requires every name | |
| 277 | Pass-and-play names | rejects the same name twice, ignoring case and spaces | |
| 278 | Pass-and-play names | starts with unique, trimmed names | |
| 279 | Pass-and-play names | keeps typed names when the screen rotates | |

## Widget: `test/widget/home_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 280 | - | shows the daily challenge, streak and game modes | |
| 281 | - | asks a new account to choose a nickname | |
| 282 | - | does not ask a guest for a nickname | |
| 283 | - | a guest is asked to sign in before challenging a friend | |
| 284 | - | explains a failed sign-out | |
| 285 | - | puts the mode cards in two columns on a tablet | |

## Widget: `test/widget/leaderboard_card_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 286 | - | shows the global ranking with your row marked | |
| 287 | - | switches to the weekly ranking | |
| 288 | - | explains a failed load | |
| 289 | - | shows an empty weekly board | |
| 290 | - | asks a guest to sign in | |

## Widget: `test/widget/login_form_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 291 | - | shows the sign-in form | |
| 292 | - | requires an email and a password | |
| 293 | - | rejects an invalid email | |
| 294 | - | signs in with the trimmed email | |
| 295 | - | shows a clear message for wrong credentials | |
| 296 | registration | asks to confirm a password of at least 8 characters | |
| 297 | registration | creates the account when the form is valid | |
| 298 | - | sends a reset link and returns to sign in | |
| 299 | - | continues as a guest | |

## Widget: `test/widget/question_packs_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 300 | - | says when there are no packs yet | |
| 301 | - | lists each pack with play, edit and share | |
| 302 | - | offers a retry when the packs cannot load | |
| 303 | - | shows the share code of a published pack | |
| 304 | - | a guest is asked to sign in to share | |
| 305 | - | checks the pack code before importing | |

## Widget: `test/widget/question_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 306 | Question screen | shows the question, four options, timer, score and lifelines | |
| 307 | Question screen | a correct answer scores base points plus time left | |
| 308 | Question screen | a wrong answer scores nothing and shows the right one | |
| 309 | Question screen | the countdown runs and ends the question at zero | |
| 310 | Question screen | answers in a row build a streak bonus | |
| 311 | Question screen | 50/50 removes two wrong answers and can be used once | |
| 312 | Question screen | skip moves on without points | |
| 313 | Question screen | pass-and-play gives each player a turn | |
| 314 | Responsive answer layout | phone portrait: answers in one column | |
| 315 | Responsive answer layout | tablet: answers in a 2×2 grid | |
| 316 | Responsive answer layout | phone landscape: answers in a 2×2 grid | |
| 317 | Responsive answer layout | rotating keeps the question, lifelines and timer | |

## Widget: `test/widget/results_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 318 | - | shows the final score, accuracy and time taken | |
| 319 | - | reviews each answer with the correct one | |
| 320 | - | lists every player for pass-and-play | |
| 321 | - | puts the score beside the review on a tablet | |

## Widget: `test/widget/voice_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 322 | - | answers by saying the letter | |
| 323 | - | answers by saying the answer text | |
| 324 | - | voice commands use lifelines and move on | |
| 325 | - | reads the question and options aloud | |
| 326 | - | explains when nothing was heard | |
| 327 | - | explains when the microphone is unavailable | |
| 328 | - | the speaker button switches reading on and off | |
| 329 | - | the question screen shows the voice button | |

## Integration: `integration_test/question_pack_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 330 | - | question pack: create a pack, play it, then the round is saved in history but not queued for the leaderboard | |

## Integration: `integration_test/solo_game_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 331 | - | solo game: answer all questions, then the result is saved in history and queued for the leaderboard | |
| 332 | - | pass-and-play game: saved in history but not queued for the leaderboard | |
