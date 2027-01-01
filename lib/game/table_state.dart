import 'ai.dart';
import 'backdrop.dart';
import 'card_pack.dart';
import 'language.dart';
import 'table_look.dart';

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
    // Tables saved before version 4.2 have no pack, and before 4.4 no backdrop,
    // before 4.5 no table, before 4.6 no language,
    // and before 4.7 no ranking points.
    ..cardPack = CardPack.values[json['cardPack'] as int? ?? 0]
    ..backdrop = Backdrop.values[json['backdrop'] as int? ?? 0]
    ..look = TableLook.values[json['look'] as int? ?? 0]
    ..language = Language.values[json['language'] as int? ?? 0]
    ..rankingPoints = json['rankingPoints'] as int? ?? 0
    ..maxScore = json['maxScore'] as int
    ..wins = json['wins'] as int
    ..losses = json['losses'] as int
    ..myScore = json['myScore'] as int
    ..oppScore = json['oppScore'] as int
    ..musicVolume = _volume(json['musicVolume'], old: 0.15, now: 0.5)
    ..clickVolume = _volume(json['clickVolume'], old: 0.3, now: 0.7)
    ..results = [
      for (final r in json['results'] as List)
        GameResult.fromJson(r as Map<String, dynamic>),
    ];

  /// The sounds of version 4.4 are softer than the earlier ones, so a volume
  /// that was never changed moves to the new default.
  static double _volume(
    Object? saved, {
    required double old,
    required double now,
  }) {
    final volume = (saved! as num).toDouble();
    return volume == old ? now : volume;
  }

  static const maxScoreChoices = [100, 150, 200, 250, 300, 350, 400, 450, 500];

  bool myTurn = false;
  AiLevel level = AiLevel.rookie;
  CardPack cardPack = CardPack.casino;
  Backdrop backdrop = Backdrop.garden;
  TableLook look = TableLook.green;
  Language language = Language.french;
  int maxScore = 300;
  int wins = 0;
  int losses = 0;
  int myScore = 0;
  int oppScore = 0;

  /// Every point ever won, multiplied by [AiLevel.rankingFactor]. It only
  /// grows, to compare players on a leaderboard.
  int rankingPoints = 0;
  double musicVolume = 0.5;
  double clickVolume = 0.7;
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
  /// Volumes, looks, the language and the ranking points are kept.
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
    'backdrop': backdrop.index,
    'look': look.index,
    'language': language.index,
    'rankingPoints': rankingPoints,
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
