import '../../data/models/models.dart';

enum ChallengeOutcome { waiting, won, lost, draw }

/// Compares the two attempts of a challenge from [playerId]'s side.
///
/// Higher score wins. On equal scores, more correct answers wins, then the
/// faster total time. Exactly equal attempts are a draw.
ChallengeOutcome compareChallenge(Challenge challenge, String playerId) {
  final opponentId = playerId == challenge.fromId
      ? challenge.toId
      : challenge.fromId;
  final mine = challenge.attempts[playerId];
  final theirs = challenge.attempts[opponentId];
  if (mine == null || theirs == null) return ChallengeOutcome.waiting;

  var diff = mine.score.compareTo(theirs.score);
  if (diff == 0) diff = mine.correctCount.compareTo(theirs.correctCount);
  if (diff == 0) diff = theirs.durationMs.compareTo(mine.durationMs);
  return switch (diff) {
    > 0 => ChallengeOutcome.won,
    < 0 => ChallengeOutcome.lost,
    _ => ChallengeOutcome.draw,
  };
}
