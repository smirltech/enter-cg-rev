import 'dart:convert';
import 'dart:math';

import 'package:enter_cg/game/ai.dart';
import 'package:enter_cg/game/game_engine.dart';
import 'package:enter_cg/game/playing_card.dart';
import 'package:enter_cg/game/table_state.dart';
import 'package:flutter_test/flutter_test.dart';

PlayingCard c(int id) => PlayingCard(id ~/ 100 * 100, id % 100);
List<PlayingCard> cards(List<int> ids) => ids.map(c).toList();

/// A prepared table where the user is to play.
GameEngine engineWith({
  required List<int> mine,
  required List<int> theirs,
  required int top,
  TableState? table,
}) {
  final e = GameEngine(table ?? TableState(), random: Random(1));
  final used = {...mine, ...theirs, top};
  e.deck.addAll(PlayingCard.fullDeck().where((x) => !used.contains(x.id)));
  e.myHand.addAll(cards(mine));
  e.oppHand.addAll(cards(theirs));
  e.discard.add(c(top));
  e.validRank = c(top).rank;
  e.validSuit = c(top).suit;
  e.table.myTurn = true;
  return e;
}

void main() {
  test('the deck has 54 distinct cards worth the original points', () {
    final deck = PlayingCard.fullDeck();
    expect(deck.toSet(), hasLength(54));
    expect(c(108).score, 25);
    expect(c(113).score, 10);
    expect(c(201).score, 1);
    expect(c(514).score, 50);
  });

  test('each level deals its own number of cards', () {
    for (final level in AiLevel.values) {
      final table = TableState()
        ..level = level
        ..myTurn = true;
      final e = GameEngine(table)..startHand();
      expect(e.myHand, hasLength(3 + level.index));
      expect(e.oppHand, hasLength(3 + level.index));
      expect(e.discard, hasLength(1));
      expect(e.phase, Phase.userTurn);
    }
  });

  test('a card must match suit or rank, eights and jokers always fit', () {
    final e = engineWith(
      mine: [103, 205, 308, 514, 412],
      theirs: [101],
      top: 105,
    );
    expect(e.canPlay(c(103)), isTrue);
    expect(e.canPlay(c(205)), isTrue);
    expect(e.canPlay(c(308)), isTrue);
    expect(e.canPlay(c(514)), isTrue);
    expect(e.canPlay(c(412)), isFalse);
    expect(e.playUserCard(c(412)), isFalse);
    expect(e.canDraw, isFalse);
  });

  test('an eight asks for a suit that the next player must follow', () {
    final e = engineWith(mine: [308, 103], theirs: [213, 412], top: 105);
    e.playUserCard(c(308));
    expect(e.phase, Phase.choosingSuit);
    e.requestSuit(Suit.spade);
    expect(e.phase, Phase.oppPlaying);
    expect(e.movingCard, c(412));
    e.completeStep();
    expect(e.requestedSuit, isNull);
    expect(e.phase, Phase.userTurn);
  });

  test('an ace lets the player play again', () {
    final e = engineWith(mine: [101, 103], theirs: [213], top: 105);
    e.playUserCard(c(101));
    expect(e.phase, Phase.userTurn);
  });

  test('2, 10 and jokers make the other draw, then you play again', () {
    for (final (card, count) in [(102, 2), (110, 4), (514, 5), (515, 5)]) {
      final e = engineWith(mine: [card, 103], theirs: [213], top: 105);
      e.playUserCard(c(card));
      for (var i = 0; i < count; i++) {
        expect(e.phase, Phase.oppPenalty);
        e.completeStep();
      }
      expect(e.oppHand, hasLength(1 + count));
      expect(e.phase, Phase.userTurn);
    }
  });

  test('the computer penalises the user and plays again', () {
    final e = engineWith(mine: [412, 104], theirs: [102, 213, 313], top: 105);
    e.playUserCard(c(104));
    expect(e.movingCard, c(102));
    e.completeStep();
    expect(e.phase, Phase.userPenalty);
    e
      ..completeStep()
      ..completeStep();
    expect(e.myHand, hasLength(3));
    expect(e.phase, isIn([Phase.oppPlaying, Phase.oppDrawing]));
  });

  test('drawing one card passes the turn', () {
    final e = engineWith(mine: [412], theirs: [213, 313], top: 105);
    expect(e.drawForUser(), isTrue);
    e.completeStep();
    expect(e.myHand, hasLength(2));
    expect(e.phase, Phase.oppDrawing);
    e.completeStep();
    expect(e.phase, Phase.userTurn);
  });

  test('the winner of a hand scores the cards left to the other', () {
    final e = engineWith(mine: [103], theirs: [208, 514, 212], top: 105);
    e.playUserCard(c(103));
    expect(e.phase, Phase.handOver);
    expect(e.table.myScore, 85);
    expect(e.table.wins, 0);
    e
      ..closeHand()
      ..startHand();
    expect(e.phase, Phase.userTurn);
    expect(e.table.myScore, 85);
  });

  test('reaching the limit ends the game and records it', () {
    final table = TableState()
      ..myScore = 280
      ..oppScore = 40;
    final e = engineWith(mine: [103], theirs: [208], top: 105, table: table);
    e.playUserCard(c(103));
    expect(table.wins, 1);
    expect(table.winPercent, 100);
    e.closeHand();
    expect(table.myScore, 0);
    expect(table.results.single.diff, 265);
    expect(table.results.single.percent, 86);
  });

  test('the discard pile is shuffled back when the deck runs out', () {
    final e = engineWith(mine: [412], theirs: [213], top: 105);
    final rest = List.of(e.deck);
    e.deck
      ..clear()
      ..add(rest.removeLast());
    e.discard.addAll(rest);
    e
      ..drawForUser()
      ..completeStep();
    expect(e.discard, [c(105)]);
    expect(e.deck, hasLength(rest.length));
  });

  test('the saved table survives a round trip', () {
    final table = TableState()
      ..level = AiLevel.advanced
      ..maxScore = 450
      ..results = [const GameResult(id: 1, user: 0, comp: 310)];
    final copy = TableState.fromJson(
      jsonDecode(jsonEncode(table.toJson())) as Map<String, dynamic>,
    );
    expect(copy.toJson(), table.toJson());
    expect(copy.results.single.percent, isNull);
  });

  test('thousands of random hands always finish with all 54 cards', () {
    final random = Random(7);
    for (var n = 0; n < 3000; n++) {
      final table = TableState()
        ..level = AiLevel.values[n % 5]
        ..myTurn = n.isEven;
      final e = GameEngine(table, random: random)..startHand();
      var steps = 0;
      while (e.phase != Phase.handOver) {
        expect(++steps, lessThan(5000));
        final all = [
          ...e.deck,
          ...e.discard,
          ...e.myHand,
          ...e.oppHand,
          ?e.movingCard,
        ];
        expect(all.toSet().length, 54);
        expect(all.length, 54);
        switch (e.phase) {
          case Phase.userTurn:
            final playable = e.myHand.where(e.canPlay).toList();
            if (playable.isEmpty) {
              expect(e.drawForUser(), isTrue);
            } else {
              e.playUserCard(playable[random.nextInt(playable.length)]);
            }
          case Phase.choosingSuit:
            e.requestSuit((1 + random.nextInt(4)) * 100);
          default:
            e.completeStep();
        }
      }
    }
  });
}
