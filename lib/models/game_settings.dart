class GameSettings {
  const GameSettings({
    required this.category,
    this.categoryId,
    required this.difficulty,
    required this.questionCount,
    required this.playerNames,
  });

  final String category;
  final int? categoryId;
  final String difficulty;
  final int questionCount;
  final List<String> playerNames;
}
