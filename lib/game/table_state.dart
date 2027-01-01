import 'ai.dart';
import 'card_pack.dart';

/// Result of one finished game (first player to reach the score limit).
class GameResult {
  const GameResult({required this.id, required this.user, required this.comp});

  factory GameResult.fromJson(Map<String, dynamic> json) => GameResult(
    id: json['id'] as int,
    user: json['user'] as int,
    comp: json['comp'] as int,
  );

  final int id;
  final int user;
  final int comp;

  int get diff => user - comp;

  /// Winning margin relative to the user's score, or null when it is zero.
  int? get percent => user == 0 ? null : (diff * 100 / user).truncate();

  Map<String, dynamic> toJson() => {'id': id, 'user': user, 'comp': comp};
}

/// Everything that is remembered between two launches of the app.
class TableState {
  TableState();

  factory TableState.fromJson(Map<String, dynamic> json) => TableState()
    ..myTurn = json['myTurn'] as bool
    ..level = AiLevel.values[json['level'] as int]
    // Tables saved before version 4.2 have no pack.
    ..cardPack = CardPack.values[json['cardPack'] as int? ?? 0]
    ..maxScore = json['maxScore'] as int
    ..wins = json['wins'] as int
    ..losses = json['losses'] as int
    ..myScore = json['myScore'] as int
    ..oppScore = json['oppScore'] as int
    ..musicVolume = (json['musicVolume'] as num).toDouble()
    ..clickVolume = (json['clickVolume'] as num).toDouble()
    ..results = [
      for (final r in json['results'] as List)
        GameResult.fromJson(r as Map<String, dynamic>),
    ];

  static const maxScoreChoices = [100, 150, 200, 250, 300, 350, 400, 450, 500];

  bool myTurn = false;
  AiLevel level = AiLevel.rookie;
  CardPack cardPack = CardPack.casino;
  int maxScore = 300;
  int wins = 0;
  int losses = 0;
  int myScore = 0;
  int oppScore = 0;
  double musicVolume = 0.15;
  double clickVolume = 0.3;
  List<GameResult> results = [];

  bool get isGameOver => myScore >= maxScore || oppScore >= maxScore;

  int get winPercent {
    final total = wins + losses;
    return total == 0 ? 0 : wins * 100 ~/ total;
  }

  GameResult? get bestResult => results.isEmpty
      ? null
      : results.reduce((a, b) => b.diff > a.diff ? b : a);

  GameResult? get worstResult => results.isEmpty
      ? null
      : results.reduce((a, b) => b.diff < a.diff ? b : a);

  /// Clears scores and statistics, and restores the default level and limit.
  /// Volumes and the card pack are kept.
  void reset() {
    myTurn = false;
    level = AiLevel.rookie;
    maxScore = 300;
    wins = losses = myScore = oppScore = 0;
    results = [];
  }

  Map<String, dynamic> toJson() => {
    'myTurn': myTurn,
    'level': level.index,
    'cardPack': cardPack.index,
    'maxScore': maxScore,
    'wins': wins,
    'losses': losses,
    'myScore': myScore,
    'oppScore': oppScore,
    'musicVolume': musicVolume,
    'clickVolume': clickVolume,
    'results': [for (final r in results) r.toJson()],
  };
}
