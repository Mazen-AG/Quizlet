# Test cases

Generated from the test files. Run them all with `scripts/run_all_tests.sh` (Linux/macOS) or `scripts\run_all_tests.cmd` (Windows); see `scripts/README.md`.

329 test cases are listed (some run once per input, so `flutter test` reports more). Fill in the Result column from the auto-test logs for the scoreboard in the project document.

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
| 76 | TriviaQuestion shared JSON (custom packs and challenges) | rejects <each invalid case> | |
| 77 | TriviaQuestion shared JSON (custom packs and challenges) | rejects something that is not a map | |

## Unit: `test/unit/repositories/challenge_store_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 78 | isFriendCode | accepts a Firebase user id | |
| 79 | isFriendCode | rejects short codes and symbols | |
| 80 | send | saves the exact question set for the friend | |
| 81 | send | rejects challenging yourself | |
| 82 | send | rejects a friend code nobody has enabled | |
| 83 | send | rejects a round with fewer questions than chosen | |
| 84 | - | loadInbox lists sent and received challenges, newest first | |
| 85 | loadQuestions | returns the stored questions | |
| 86 | loadQuestions | rejects a challenge with too few questions | |
| 87 | - | loadScores reads each player’s attempt | |

## Unit: `test/unit/repositories/firestore_score_store_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 88 | solo scores | adds the points to the global and weekly leaderboards | |
| 89 | solo scores | adds up the global total of several matches | |
| 90 | solo scores | a retried upload of the same match does not count twice | |
| 91 | solo scores | keeps the best weekly score, not the latest | |
| 92 | challenge attempts | saves the attempt without touching the leaderboards | |
| 93 | challenge attempts | only the first completed attempt counts | |
| 94 | challenge attempts | an earlier attempt uploaded late replaces a later one | |
| 95 | challenge attempts | rejects a player who is not part of the challenge | |
| 96 | challenge attempts | rejects a challenge that does not exist | |
| 97 | - | stores the completion time as a timestamp | |

## Unit: `test/unit/repositories/leaderboard_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 98 | - | ranks the global leaderboard from the highest score | |
| 99 | - | players with the same score share a rank | |
| 100 | - | shows "Player" when someone has no nickname | |
| 101 | - | adds your own rank when you are outside the top ten | |
| 102 | - | reads only this week for the weekly ranking | |

## Unit: `test/unit/repositories/player_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 103 | open | uses the nickname saved on the phone | |
| 104 | open | saves a new player without a nickname | |
| 105 | reserveNickname | claims a free nickname | |
| 106 | reserveNickname | refuses a nickname another player has, ignoring case | |
| 107 | reserveNickname | releases the old nickname when renaming | |
| 108 | reserveNickname | allows changing only the capitals of your own name | |
| 109 | - | watchProfile follows nickname changes and saves them | |

## Unit: `test/unit/repositories/shared_question_pack_store_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 110 | - | a published pack can be fetched with its code | |
| 111 | - | saves the owner with the shared pack | |
| 112 | - | rejects a code with the wrong format | |
| 113 | - | explains when no pack has the code | |
| 114 | - | rejects a shared pack with an invalid question | |

## Unit: `test/unit/repositories/trivia_repository_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 115 | loadRound | returns online questions and caches them for offline play | |
| 116 | loadRound | still returns online questions if caching fails | |
| 117 | loadRound | plays cached questions when the API cannot be reached | |
| 118 | loadRound | explains when there are not enough cached questions | |
| 119 | loadRound | shows API errors that the cache cannot fix | |
| 120 | loadCategories | returns API categories and saves them | |
| 121 | loadCategories | uses saved categories when offline | |
| 122 | loadCategories | fails when offline with nothing saved | |
| 123 | - | markShown records the question in the cache | |

## Unit: `test/unit/validation/validation_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 124 | Nickname validation (3–15 characters) | accepts names of 3 and 15 characters | |
| 125 | Nickname validation (3–15 characters) | rejects names that are too short or too long | |
| 126 | Nickname validation (3–15 characters) | ignores spaces around the name | |
| 127 | Nickname validation (3–15 characters) | counts characters, not bytes | |
| 128 | Nickname validation (3–15 characters) | rejects slashes and control characters | |
| 129 | Email validation | accepts a normal address | |
| 130 | Email validation | rejects empty and malformed addresses | |
| 131 | Question pack validation (5–50 questions, title) | rejects an empty title | |
| 132 | Question pack validation (5–50 questions, title) | rejects fewer than 5 questions | |
| 133 | Question pack validation (5–50 questions, title) | rejects more than 50 questions | |

## Unit: `test/unit/view_models/app_settings_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 134 | - | uses the system theme and no notifications on first launch | |
| 135 | - | saves the theme and restores it on the next launch | |
| 136 | - | saves notification choices | |

## Unit: `test/unit/view_models/challenge_details_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 137 | pending | is false when no attempt is waiting to sync | |
| 138 | pending | is true when this challenge’s score is queued | |
| 139 | pending | ignores queued scores of other rounds | |
| 140 | pending | is checked again when the player comes back from the round | |
| 141 | scoresFor | finds your score and your friend’s as the sender | |
| 142 | scoresFor | works the same for the recipient | |
| 143 | - | outcome compares both scores | |
| 144 | - | loads the challenge, its scores and its questions | |

## Unit: `test/unit/view_models/challenges_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 145 | tabs | shows the received challenges first | |
| 146 | tabs | switches to the sent challenges | |
| 147 | validateFriendCode | rejects your own code | |
| 148 | validateFriendCode | rejects a code with the wrong format | |
| 149 | validateFriendCode | accepts a friend’s code | |
| 150 | - | enableFriendCode lets friends find you | |
| 151 | send | sends the loaded round and switches to the sent tab | |
| 152 | send | explains when the friend code is unknown | |
| 153 | send | shows the API message when questions cannot load | |

## Unit: `test/unit/view_models/game_setup_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 154 | loadCategories | shows the categories from the API | |
| 155 | loadCategories | marks categories that came from the offline cache | |
| 156 | loadCategories | keeps the basic categories when loading fails | |
| 157 | loadCategories | resets a chosen category that no longer exists | |
| 158 | validateName | requires a name | |
| 159 | validateName | rejects the same name twice, ignoring case and spaces | |
| 160 | validateName | ignores the hidden fields of players not playing | |
| 161 | buildSettings | a solo round has no player names | |
| 162 | buildSettings | pass-and-play keeps the trimmed names of the chosen players | |
| 163 | buildSettings | uses the chosen category id and name | |
| 164 | - | offers 5 to 50 questions and 2 to 4 players | |
| 165 | - | notifies the screen when a choice changes | |
| 166 | - | starts in pass-and-play when asked | |

## Unit: `test/unit/view_models/home_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 167 | daily streak | loads the signed-in player’s streak | |
| 168 | daily streak | is empty when nobody is signed in | |
| 169 | daily streak | reloads when the app comes back | |
| 170 | canChallenge | is false without a player | |
| 171 | canChallenge | is false for a guest | |
| 172 | canChallenge | is true for a signed-in account | |
| 173 | parseNotificationPayload | opens the daily challenge | |
| 174 | parseNotificationPayload | opens a friend challenge | |
| 175 | parseNotificationPayload | ignores a notification for another player | |
| 176 | parseNotificationPayload | ignores a friend challenge for a guest | |
| 177 | parseNotificationPayload | ignores a malformed payload or no player | |
| 178 | - | takeNotificationTarget reads and clears the tapped one | |
| 179 | signOut | signs out and clears the notifications | |
| 180 | signOut | reports a failed sign-out | |
| 181 | notification checks | check right away when notifications are supported | |
| 182 | notification checks | do nothing where notifications are not supported | |

## Unit: `test/unit/view_models/leaderboard_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 183 | - | loads the global ranking when created | |
| 184 | - | switches to the weekly ranking | |
| 185 | - | reports a failed load | |
| 186 | - | notifies listeners while loading and when done | |
| 187 | - | reloads after queued scores finish uploading | |
| 188 | - | does nothing for a guest without an account | |
| 189 | - | stops listening to uploads when disposed | |

## Unit: `test/unit/view_models/profile_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 190 | setPlayer | opens a guest without listening to the cloud profile | |
| 191 | setPlayer | loads the saved nickname of a registered player | |
| 192 | setPlayer | follows nickname changes from the cloud | |
| 193 | setPlayer | keeps the account if the saved profile cannot load | |
| 194 | setPlayer | clears the player on sign-out | |
| 195 | saveNickname | asks a guest to sign in | |
| 196 | saveNickname | rejects an invalid nickname before contacting the cloud | |
| 197 | saveNickname | reports a nickname that is already taken | |
| 198 | saveNickname | saves a free nickname | |
| 199 | saveNickname | reports a failed save | |

## Unit: `test/unit/view_models/question_packs_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 200 | - | lists the player’s packs | |
| 201 | - | refresh loads the list again and notifies the screen | |
| 202 | loadPack | returns the saved pack | |
| 203 | loadPack | explains a pack that no longer exists | |
| 204 | run | is busy while the action runs | |
| 205 | run | returns the message of a validation error | |
| 206 | run | returns the message of an ArgumentError | |
| 207 | run | returns the general message for other errors | |
| 208 | run | does not start a second action while one runs | |
| 209 | sharing | publishes the pack and returns its code | |
| 210 | sharing | guests cannot share or import | |
| 211 | sharing | importing saves a copy and refreshes the list | |

## Unit: `test/unit/view_models/question_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 212 | loading | starts at the first question with the full time | |
| 213 | loading | loads an online round from the repository | |
| 214 | loading | marks offline questions as shown so they do not repeat | |
| 215 | loading | shows the API error message | |
| 216 | loading | explains a challenge that cannot load | |
| 217 | loading | plays the sample round after an error | |
| 218 | answering | a correct answer scores base points plus the time left | |
| 219 | answering | a wrong answer scores nothing | |
| 220 | answering | a question can only be answered once | |
| 221 | answering | correct answers in a row build a streak | |
| 222 | answering | tells the screen when a question starts and ends | |
| 223 | lifelines | 50/50 hides two wrong answers and can be used once | |
| 224 | lifelines | skip ends the question without points, once per round | |
| 225 | pass-and-play | players take turns and keep their own scores | |
| 226 | pass-and-play | each player has their own lifelines | |
| 227 | finishing | next returns nothing until the last question | |
| 228 | finishing | returns the result with every answer after the last one | |
| 229 | finishing | a sample round is saved as mixed trivia | |
| 230 | countdown | counts down every second | |
| 231 | countdown | ends the question when the time runs out | |
| 232 | countdown | stops counting once answered | |
| 233 | - | answering before the questions load does nothing | |

## Unit: `test/unit/view_models/results_view_model_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 234 | - | works out the summary of the round | |
| 235 | - | does not save a round without an owner | |
| 236 | - | saves the match, starts the score sync and reports it | |
| 237 | - | keeps the challenge id with a challenge round | |
| 238 | - | a question pack round is not synced to the leaderboard | |
| 239 | - | does not sync for a different signed-in player | |
| 240 | - | records the daily challenge streak | |
| 241 | - | a sample round does not count for the daily streak | |
| 242 | - | a failed save can be retried | |

## Unit: `test/unit/voice/voice_commands_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 243 | parseVoiceAnswer | <each spoken answer> selects the right option | |
| 244 | parseVoiceAnswer | returns null for words that are not an answer | |
| 245 | parseVoiceAnswer | prefers the exact answer text over a letter | |
| 246 | parseVoiceAnswer | prefers the longest answer that was said | |
| 247 | parseVoiceAnswer | ignores letters beyond the number of options | |
| 248 | questionScript (read aloud) | reads the question and all four options with letters | |
| 249 | questionScript (read aloud) | skips options removed by 50/50 | |
| 250 | matchVoiceCommand | finds a command inside a sentence | |
| 251 | matchVoiceCommand | checks longer phrases first | |
| 252 | matchVoiceCommand | matches whole words only | |
| 253 | matchVoiceCommand | ignores case and punctuation | |
| 254 | matchVoiceCommand | returns null when nothing matches | |
| 255 | - | resultScript reads the final score and accuracy | |

## Widget: `test/widget/accuracy_chart_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 256 | AccuracyStats | adds up the overall accuracy | |
| 257 | AccuracyStats | an empty history has no accuracy | |
| 258 | AccuracyStats | a point gives its ratio and percent | |
| 259 | Accuracy charts on the profile | loads the player's statistics | |
| 260 | Accuracy charts on the profile | shows overall accuracy and a bar per category | |
| 261 | Accuracy charts on the profile | describes the charts for screen readers | |
| 262 | Accuracy charts on the profile | puts the two charts side by side on a tablet | |
| 263 | Accuracy charts on the profile | invites a new player to play first | |
| 264 | Accuracy charts on the profile | offers a retry when loading fails | |

## Widget: `test/widget/challenges_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 265 | - | says when no challenges were received | |
| 266 | - | lists received challenges and switches to sent ones | |
| 267 | - | checks the friend code before continuing | |

## Widget: `test/widget/game_setup_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 268 | - | loads categories from the API repository | |
| 269 | - | offers a retry when categories cannot load | |
| 270 | - | starts a solo round with the default 10 questions | |
| 271 | - | offers 5 to 50 questions | |
| 272 | Pass-and-play names | shows two name fields by default | |
| 273 | Pass-and-play names | requires every name | |
| 274 | Pass-and-play names | rejects the same name twice, ignoring case and spaces | |
| 275 | Pass-and-play names | starts with unique, trimmed names | |
| 276 | Pass-and-play names | keeps typed names when the screen rotates | |

## Widget: `test/widget/home_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 277 | - | shows the daily challenge, streak and game modes | |
| 278 | - | asks a new account to choose a nickname | |
| 279 | - | does not ask a guest for a nickname | |
| 280 | - | a guest is asked to sign in before challenging a friend | |
| 281 | - | explains a failed sign-out | |
| 282 | - | puts the mode cards in two columns on a tablet | |

## Widget: `test/widget/leaderboard_card_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 283 | - | shows the global ranking with your row marked | |
| 284 | - | switches to the weekly ranking | |
| 285 | - | explains a failed load | |
| 286 | - | shows an empty weekly board | |
| 287 | - | asks a guest to sign in | |

## Widget: `test/widget/login_form_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 288 | - | shows the sign-in form | |
| 289 | - | requires an email and a password | |
| 290 | - | rejects an invalid email | |
| 291 | - | signs in with the trimmed email | |
| 292 | - | shows a clear message for wrong credentials | |
| 293 | registration | asks to confirm a password of at least 8 characters | |
| 294 | registration | creates the account when the form is valid | |
| 295 | - | sends a reset link and returns to sign in | |
| 296 | - | continues as a guest | |

## Widget: `test/widget/question_packs_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 297 | - | says when there are no packs yet | |
| 298 | - | lists each pack with play, edit and share | |
| 299 | - | offers a retry when the packs cannot load | |
| 300 | - | shows the share code of a published pack | |
| 301 | - | a guest is asked to sign in to share | |
| 302 | - | checks the pack code before importing | |

## Widget: `test/widget/question_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 303 | Question screen | shows the question, four options, timer, score and lifelines | |
| 304 | Question screen | a correct answer scores base points plus time left | |
| 305 | Question screen | a wrong answer scores nothing and shows the right one | |
| 306 | Question screen | the countdown runs and ends the question at zero | |
| 307 | Question screen | answers in a row build a streak bonus | |
| 308 | Question screen | 50/50 removes two wrong answers and can be used once | |
| 309 | Question screen | skip moves on without points | |
| 310 | Question screen | pass-and-play gives each player a turn | |
| 311 | Responsive answer layout | phone portrait: answers in one column | |
| 312 | Responsive answer layout | tablet: answers in a 2×2 grid | |
| 313 | Responsive answer layout | phone landscape: answers in a 2×2 grid | |
| 314 | Responsive answer layout | rotating keeps the question, lifelines and timer | |

## Widget: `test/widget/results_screen_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 315 | - | shows the final score, accuracy and time taken | |
| 316 | - | reviews each answer with the correct one | |
| 317 | - | lists every player for pass-and-play | |
| 318 | - | puts the score beside the review on a tablet | |

## Widget: `test/widget/voice_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 319 | - | answers by saying the letter | |
| 320 | - | answers by saying the answer text | |
| 321 | - | voice commands use lifelines and move on | |
| 322 | - | reads the question and options aloud | |
| 323 | - | explains when nothing was heard | |
| 324 | - | explains when the microphone is unavailable | |
| 325 | - | the speaker button switches reading on and off | |
| 326 | - | the question screen shows the voice button | |

## Integration: `integration_test/question_pack_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 327 | - | question pack: create a pack, play it, then the round is saved in history but not queued for the leaderboard | |

## Integration: `integration_test/solo_game_test.dart`

| # | Group | Test case | Result |
|---|---|---|---|
| 328 | - | solo game: answer all questions, then the result is saved in history and queued for the leaderboard | |
| 329 | - | pass-and-play game: saved in history but not queued for the leaderboard | |
