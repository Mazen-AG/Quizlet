# SQLite and score synchronization

Scores are saved with the match in a single SQLite transaction. The queue
records the Firebase UID captured when the round starts. The Provider
controller reads only the active registered player's queue and removes an
entry after Firestore acknowledges it. It retries every 15 seconds while
there is a failed upload and the app is open, and tries again on resume
or when another round is saved. Old entries without a UID are kept locally.

- **Retried score upload.** Use the local match ID as the document ID under
  the player's scores. Firestore writes this receipt and the weekly update
  in one transaction. If a response is lost, the retry finds the receipt
  and acknowledges the same score without writing it again.
- **Weekly best score.** Use the Monday UTC date of the completed match as
  the week ID. Compare the new score with the player's saved best in the same
  transaction. The highest score wins and equal scores keep the saved result.
- **Repeated challenge attempt.** Each challenge has one attempt document
  per participant. The earliest completion timestamp takes precedence, with
  the lower match ID breaking a timestamp tie. This lets an earlier round
  played offline take precedence when it reaches Firestore later. Challenge
  timestamps come from the recording device.

Firestore rules enforce account ownership, immutable score receipts,
increasing weekly bests, and challenge membership and attempt ordering.
Challenge gameplay can pass the challenge ID and its saved question loader
to the existing question screen. A challenge document must contain
`senderUid` and `recipientUid`. The friend-challenge UI is a separate feature.

Use `firebase emulators:start --only auth,firestore` with a demo project to
exercise the rules locally. A live database requires a region and deployment
of `firestore.rules` to the team's Firebase project.
