// Measures the strength of each level: `dart run tool/level_strength.dart`.
//
// Every level plays the same opponent with the same number of cards, so only
// the strategy makes the difference.
// ignore_for_file: avoid_print
import 'dart:isolate';
import 'dart:math';

import 'package:enter_cg/game/ai.dart';
import 'package:enter_cg/game/game_engine.dart';
import 'package:enter_cg/game/hand_simulator.dart';
import 'package:enter_cg/game/table_state.dart';

typedef Result = ({double wins, double points, int slowest});

Result measure(AiLevel level, AiLevel opponent, int hands, int seed) {
  final random = Random(seed);
  var wins = 0;
  var points = 0;
  var slowest = 0;
  for (var n = 0; n < hands; n++) {
    final table = TableState()
      ..level = level
      ..myTurn = n.isEven;
    final e = GameEngine(table, random: random)..startHand(cards: 7);
    final watch = Stopwatch();
    for (var step = 0; e.phase != Phase.handOver && step < 3000; step++) {
      switch (e.phase) {
        case Phase.userTurn:
          final view = TableView(
            hand: [for (final c in e.myHand) c.id],
            suit: e.validSuit,
            rank: e.validRank,
            suitWasRequested: e.requestedSuit != null,
            otherCount: e.oppHand.length,
            discard: [for (final c in e.discard.reversed) c.id],
          );
          final card = Ai.choose(view, opponent, random);
          if (card == null || !e.playUserCard(card)) {
            final any = e.myHand.where(e.canPlay).firstOrNull;
            any == null ? e.drawForUser() : e.playUserCard(any);
          }
        case Phase.choosingSuit:
          e.requestSuit(Ai.chooseSuit(e.myHand));
        default:
          watch
            ..reset()
            ..start();
          e.completeStep();
          watch.stop();
          slowest = max(slowest, watch.elapsedMilliseconds);
      }
    }
    if (e.phase != Phase.handOver) continue;
    if (!e.userWonHand) wins++;
    points += table.oppScore - table.myScore;
  }
  return (wins: wins / hands, points: points / hands, slowest: slowest);
}

Future<void> main() async {
  const opponents = [AiLevel.beginner, AiLevel.advanced];
  final cells = {for (final l in AiLevel.values) l: List.filled(2, '')};
  // The slowest first, four at a time.
  final jobs = [
    for (final level in AiLevel.values.reversed)
      for (var o = 0; o < opponents.length; o++) (level, o),
  ].iterator;
  Future<void> worker() async {
    while (jobs.moveNext()) {
      final (level, o) = jobs.current;
      final hands = switch (level) {
        AiLevel.legend => 700,
        AiLevel.master => 2000,
        _ => 10000,
      };
      final opponent = opponents[o];
      final r = await Isolate.run(() => measure(level, opponent, hands, o));
      cells[level]![o] =
          '${opponent.label}: ${(r.wins * 100).toStringAsFixed(1)} % '
          '${r.points.toStringAsFixed(1)} pts (${r.slowest} ms)';
    }
  }

  await Future.wait([for (var i = 0; i < 4; i++) worker()]);
  cells.forEach((l, c) => print('${l.label.padRight(14)} ${c.join(' | ')}'));
}
