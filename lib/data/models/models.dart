import 'dart:convert';

import 'trivia_question.dart';

export 'trivia_question.dart';

/// A trivia category as listed by `/api_category.php`.
class Category {
  const Category({required this.id, required this.name});

  /// Id 0 means "any category".
  static const any = Category(id: 0, name: 'Any category');

  factory Category.fromApiJson(Map<String, dynamic> json) =>
      Category(id: json['id'] as int, name: json['name'] as String);

  factory Category.fromDb(Map<String, Object?> row) =>
      Category(id: row['id'] as int, name: row['name'] as String);

  final int id;
  final String name;

  /// Open Trivia DB names some categories "Entertainment: Film"; the short
  /// name drops the group prefix for small screens.
  String get shortName {
    final index = name.indexOf(': ');
    return index == -1 ? name : name.substring(index + 2);
  }

  @override
  bool operator ==(Object other) => other is Category && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

enum GameMode { solo, passAndPlay, challenge, pack, daily }

enum Difficulty {
  any('Any difficulty'),
  easy('Easy'),
  medium('Medium'),
  hard('Hard');

  const Difficulty(this.label);
  final String label;

  /// The value sent to the API, or null for any difficulty.
  String? get apiValue => this == any ? null : name;
}

/// Everything chosen on the Game Setup screen.
class GameSettings {
  const GameSettings({
    this.mode = GameMode.solo,
    this.category = Category.any,
    this.difficulty = Difficulty.any,
    this.questionCount = 10,
    this.playerNames = const [],
    this.fixedQuestions,
    this.challengeId,
    this.packId,
    this.title,
  });

  final GameMode mode;
  final Category category;
  final Difficulty difficulty;
  final int questionCount;

  /// Pass-and-play only: 2 to 4 names. Empty means one player.
  final List<String> playerNames;

  /// A challenge or a question pack brings its own questions.
  final List<TriviaQuestion>? fixedQuestions;
  final String? challengeId;
  final String? packId;

  /// Optional heading, such as the pack title.
  final String? title;
}

/// One answer given during a match, saved in `match_answers`.
class AnswerRecord {
  const AnswerRecord({
    required this.position,
    required this.playerName,
    required this.question,
    required this.correctAnswer,
    required this.chosenAnswer,
    required this.timeTakenMs,
    required this.points,
  });

  factory AnswerRecord.fromDb(Map<String, Object?> row) => AnswerRecord(
    position: row['position'] as int,
    playerName: row['player_name'] as String,
    question: row['question'] as String,
    correctAnswer: row['correct_answer'] as String,
    chosenAnswer: row['chosen_answer'] as String?,
    timeTakenMs: row['time_taken_ms'] as int,
    points: row['points'] as int,
  );

  final int position;
  final String playerName;
  final String question;
  final String correctAnswer;

  /// Null when the player skipped or ran out of time.
  final String? chosenAnswer;
  final int timeTakenMs;
  final int points;

  bool get isCorrect => chosenAnswer == correctAnswer;

  Map<String, Object?> toDb(String matchId) => {
    'match_id': matchId,
    'position': position,
    'player_name': playerName,
    'question': question,
    'correct_answer': correctAnswer,
    'chosen_answer': chosenAnswer,
    'is_correct': isCorrect ? 1 : 0,
    'time_taken_ms': timeTakenMs,
    'points': points,
  };
}

/// A finished game, saved in `matches`.
class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.playerId,
    required this.mode,
    required this.categoryId,
    required this.categoryName,
    required this.difficulty,
    required this.totalScore,
    required this.correctCount,
    required this.questionCount,
    required this.durationMs,
    required this.finishedAt,
    this.playerScores = const {},
    this.challengeId,
    this.packId,
    this.answers = const [],
  });

  factory MatchRecord.fromDb(
    Map<String, Object?> row, [
    List<AnswerRecord> answers = const [],
  ]) {
    return MatchRecord(
      id: row['id'] as String,
      playerId: row['player_id'] as String,
      mode: GameMode.values.byName(row['mode'] as String),
      categoryId: row['category_id'] as int,
      categoryName: row['category_name'] as String,
      difficulty: row['difficulty'] as String,
      totalScore: row['total_score'] as int,
      correctCount: row['correct_count'] as int,
      questionCount: row['question_count'] as int,
      durationMs: row['duration_ms'] as int,
      finishedAt: DateTime.fromMillisecondsSinceEpoch(
        row['finished_at'] as int,
      ),
      playerScores: (jsonDecode(row['player_scores'] as String) as Map)
          .cast<String, int>(),
      challengeId: row['challenge_id'] as String?,
      packId: row['pack_id'] as String?,
      answers: answers,
    );
  }

  /// Generated on the device (UUID v4). Also the idempotency key for the
  /// leaderboard upload, so a retried upload is never counted twice.
  final String id;
  final String playerId;
  final GameMode mode;
  final int categoryId;
  final String categoryName;
  final String difficulty;

  /// Score of the main player (the only player outside pass-and-play).
  final int totalScore;
  final int correctCount;
  final int questionCount;
  final int durationMs;
  final DateTime finishedAt;

  /// Pass-and-play scores by player name.
  final Map<String, int> playerScores;
  final String? challengeId;
  final String? packId;
  final List<AnswerRecord> answers;

  double get accuracy => questionCount == 0 ? 0 : correctCount / questionCount;

  /// Only solo, daily and challenge games count for the leaderboards.
  bool get countsForLeaderboard =>
      mode == GameMode.solo || mode == GameMode.daily;

  Map<String, Object?> toDb() => {
    'id': id,
    'player_id': playerId,
    'mode': mode.name,
    'category_id': categoryId,
    'category_name': categoryName,
    'difficulty': difficulty,
    'total_score': totalScore,
    'correct_count': correctCount,
    'question_count': questionCount,
    'duration_ms': durationMs,
    'finished_at': finishedAt.millisecondsSinceEpoch,
    'player_scores': jsonEncode(playerScores),
    'challenge_id': challengeId,
    'pack_id': packId,
  };
}

/// The local player, saved in `players`.
class PlayerProfile {
  const PlayerProfile({
    required this.id,
    required this.nickname,
    this.email,
    this.isGuest = false,
  });

  factory PlayerProfile.fromDb(Map<String, Object?> row) => PlayerProfile(
    id: row['id'] as String,
    nickname: row['nickname'] as String,
    email: row['email'] as String?,
    isGuest: row['is_guest'] == 1,
  );

  final String id;
  final String nickname;
  final String? email;

  /// Guests play offline only; nothing is uploaded for them.
  final bool isGuest;

  Map<String, Object?> toDb() => {
    'id': id,
    'nickname': nickname,
    'email': email,
    'is_guest': isGuest ? 1 : 0,
  };
}

/// A row on the global or weekly leaderboard.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.playerId,
    required this.nickname,
    required this.score,
    this.rank = 0,
  });

  final String playerId;
  final String nickname;
  final int score;
  final int rank;
}

/// A custom question pack, saved in `question_packs` + `pack_questions`.
class QuestionPack {
  const QuestionPack({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.questions,
    required this.updatedAt,
    this.shareCode,
    this.ownerNickname = '',
  });

  factory QuestionPack.fromMap(Map<String, dynamic> map) => QuestionPack(
    id: map['id'] as String,
    ownerId: map['owner_id'] as String,
    ownerNickname: (map['owner_nickname'] as String?) ?? '',
    title: map['title'] as String,
    description: (map['description'] as String?) ?? '',
    shareCode: map['share_code'] as String?,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    questions: [
      for (final question in map['questions'] as List)
        TriviaQuestion.fromMap(Map<String, dynamic>.from(question as Map)),
    ],
  );

  final String id;
  final String ownerId;
  final String ownerNickname;
  final String title;
  final String description;

  /// Set once the pack has been shared; others import it with this code.
  final String? shareCode;
  final DateTime updatedAt;
  final List<TriviaQuestion> questions;

  bool get isShared => shareCode != null;

  QuestionPack copyWith({
    String? title,
    String? description,
    String? shareCode,
    DateTime? updatedAt,
    List<TriviaQuestion>? questions,
  }) {
    return QuestionPack(
      id: id,
      ownerId: ownerId,
      ownerNickname: ownerNickname,
      title: title ?? this.title,
      description: description ?? this.description,
      shareCode: shareCode ?? this.shareCode,
      updatedAt: updatedAt ?? this.updatedAt,
      questions: questions ?? this.questions,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'owner_id': ownerId,
    'owner_nickname': ownerNickname,
    'title': title,
    'description': description,
    'share_code': shareCode,
    'updated_at': updatedAt.millisecondsSinceEpoch,
    'questions': [for (final question in questions) question.toMap()],
  };
}

/// One attempt at a challenge.
class ChallengeAttempt {
  const ChallengeAttempt({
    required this.playerId,
    required this.nickname,
    required this.score,
    required this.correctCount,
    required this.durationMs,
  });

  factory ChallengeAttempt.fromMap(Map<String, dynamic> map) =>
      ChallengeAttempt(
        playerId: map['player_id'] as String,
        nickname: map['nickname'] as String,
        score: map['score'] as int,
        correctCount: map['correct_count'] as int,
        durationMs: map['duration_ms'] as int,
      );

  final String playerId;
  final String nickname;
  final int score;
  final int correctCount;
  final int durationMs;

  Map<String, dynamic> toMap() => {
    'player_id': playerId,
    'nickname': nickname,
    'score': score,
    'correct_count': correctCount,
    'duration_ms': durationMs,
  };
}

/// A friend challenge: the same question set for both players.
class Challenge {
  const Challenge({
    required this.id,
    required this.fromId,
    required this.fromNickname,
    required this.toId,
    required this.toNickname,
    required this.categoryName,
    required this.questions,
    required this.createdAt,
    this.attempts = const {},
  });

  factory Challenge.fromMap(Map<String, dynamic> map) => Challenge(
    id: map['id'] as String,
    fromId: map['from_id'] as String,
    fromNickname: map['from_nickname'] as String,
    toId: map['to_id'] as String,
    toNickname: map['to_nickname'] as String,
    categoryName: (map['category_name'] as String?) ?? '',
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    questions: [
      for (final question in map['questions'] as List)
        TriviaQuestion.fromMap(Map<String, dynamic>.from(question as Map)),
    ],
    attempts: {
      for (final entry in ((map['attempts'] as Map?) ?? const {}).entries)
        entry.key as String: ChallengeAttempt.fromMap(
          Map<String, dynamic>.from(entry.value as Map),
        ),
    },
  );

  final String id;
  final String fromId;
  final String fromNickname;
  final String toId;
  final String toNickname;
  final String categoryName;

  /// The exact question set, stored so both players get the same questions.
  final List<TriviaQuestion> questions;
  final DateTime createdAt;

  /// The first completed attempt of each player, by player id.
  final Map<String, ChallengeAttempt> attempts;

  bool hasPlayed(String playerId) => attempts.containsKey(playerId);

  Map<String, dynamic> toMap() => {
    'id': id,
    'from_id': fromId,
    'from_nickname': fromNickname,
    'to_id': toId,
    'to_nickname': toNickname,
    'category_name': categoryName,
    'created_at': createdAt.millisecondsSinceEpoch,
    'questions': [for (final question in questions) question.toMap()],
    'attempts': {
      for (final entry in attempts.entries) entry.key: entry.value.toMap(),
    },
  };
}

/// What a waiting upload is.
enum PendingKind { score, challengeResult, packUpsert }

/// A change made offline, waiting in `pending_scores` for upload.
class PendingChange {
  const PendingChange({
    required this.id,
    required this.kind,
    required this.payload,
    required this.createdAt,
    this.attempts = 0,
    this.lastError,
  });

  factory PendingChange.fromDb(Map<String, Object?> row) => PendingChange(
    id: row['id'] as String,
    kind: PendingKind.values.byName(row['kind'] as String),
    payload: jsonDecode(row['payload'] as String) as Map<String, dynamic>,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    attempts: row['attempts'] as int,
    lastError: row['last_error'] as String?,
  );

  /// The match id, challenge id + player, or pack id. Primary key, so the
  /// same change cannot be queued twice.
  final String id;
  final PendingKind kind;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int attempts;
  final String? lastError;

  Map<String, Object?> toDb() => {
    'id': id,
    'kind': kind.name,
    'payload': jsonEncode(payload),
    'created_at': createdAt.millisecondsSinceEpoch,
    'attempts': attempts,
    'last_error': lastError,
  };
}

/// Accuracy for one category, used by the profile chart.
class CategoryAccuracy {
  const CategoryAccuracy({
    required this.categoryName,
    required this.correct,
    required this.answered,
  });

  final String categoryName;
  final int correct;
  final int answered;

  double get accuracy => answered == 0 ? 0 : correct / answered;
}
