import 'dart:convert';
import 'dart:math';

import 'package:enter_cg/game/ai.dart';
import 'package:enter_cg/game/backdrop.dart';
import 'package:enter_cg/game/card_pack.dart';
import 'package:enter_cg/game/game_engine.dart';
import 'package:enter_cg/game/hand_simulator.dart';
import 'package:enter_cg/game/language.dart';
import 'package:enter_cg/game/playing_card.dart';
import 'package:enter_cg/game/table_look.dart';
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
      expect(e.myHand, hasLength(level.startingHand));
      expect(e.oppHand, hasLength(level.startingHand));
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
    final e = engineWith(
      mine: [412, 104],
      theirs: [102, 213, 313],
      top: 105,
      table: TableState()..level = AiLevel.advanced,
    );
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

  group('drawing', () {
    /// The user has nothing to play; [next] are the next cards of the deck.
    GameEngine drawing(List<int> next, {List<int> theirs = const [213, 313]}) {
      final e = engineWith(mine: [412, 409], theirs: theirs, top: 105);
      final wanted = cards(next);
      e.deck
        ..removeWhere(wanted.contains)
        ..insertAll(0, wanted);
      return e;
    }

    test('a card that does not fit passes the turn', () {
      final e = drawing([207, 306]);
      expect(e.drawForUser(), isTrue);
      e.completeStep();
      expect(e.myHand, hasLength(3));
      expect(e.phase, Phase.oppDrawing);
      e.completeStep();
      expect(e.oppHand, hasLength(3));
      expect(e.phase, Phase.userTurn);
      expect(e.drawnCard, isNull);
      expect(e.canRelease, isFalse);
    });

    test('a card that fits is ready to be played', () {
      final e = drawing([109])
        ..drawForUser()
        ..completeStep();
      expect(e.phase, Phase.userTurn);
      expect(e.selection, [c(109)]);
      expect(e.canDraw, isFalse);
      expect(e.canPlay(c(412)), isFalse);
      // The other 9 may go with it.
      expect(e.toggleSelection(c(409)), isTrue);
      e
        ..playNextSelected()
        ..playNextSelected();
      expect(e.discard.take(2), cards([409, 109]));
      expect(e.myHand, [c(412)]);
      expect(e.phase, isNot(Phase.userTurn));
    });

    test('a card that fits may be kept', () {
      final e = drawing([109])
        ..drawForUser()
        ..completeStep();
      expect(e.canRelease, isTrue);
      e.release();
      expect(e.myHand, hasLength(3));
      expect(e.discard, hasLength(1));
      expect(e.drawnCard, isNull);
      expect(e.phase, isIn([Phase.oppPlaying, Phase.oppDrawing]));
    });

    test('a drawn eight asks for a suit', () {
      final e = drawing([208])
        ..drawForUser()
        ..completeStep()
        ..playNextSelected();
      expect(e.phase, Phase.choosingSuit);
    });

    test('keeping a card on a starting eight asks for no suit', () {
      final e = engineWith(mine: [412], theirs: [213], top: 108);
      e.deck
        ..remove(c(103))
        ..insert(0, c(103));
      e
        ..drawForUser()
        ..completeStep()
        ..release();
      expect(e.phase, isNot(Phase.choosingSuit));
    });

    test('the computer plays what it draws too', () {
      for (final level in AiLevel.values.skip(2).take(3)) {
        final e = drawing([207, 109])..table.level = level;
        e
          ..drawForUser()
          ..completeStep()
          ..completeStep();
        expect(e.phase, Phase.oppChoosing);
        expect(e.oppHand, contains(c(109)));
        e.completeStep();
        expect(e.movingCard, c(109));
        e.completeStep();
        expect(e.discard.first, c(109));
        expect(e.oppHand, hasLength(2));
        expect(e.phase, Phase.userTurn);
      }
    });
  });

  test('the winner of a hand scores the cards left to the other', () {
    final e = engineWith(mine: [103], theirs: [208, 514, 212], top: 105);
    e.playUserCard(c(103));
    expect(e.phase, Phase.handOver);
    expect(e.table.myScore, 85);
    expect(e.rankingGain, 85);
    expect(e.table.wins, 0);
    e
      ..closeHand()
      ..startHand();
    expect(e.phase, Phase.userTurn);
    expect(e.table.myScore, 85);
  });

  test('points count more in the ranking against a stronger computer', () {
    final table = TableState()..level = AiLevel.legend;
    engineWith(
      mine: [103],
      theirs: [208],
      top: 105,
      table: table,
    ).playUserCard(c(103));
    expect(table.rankingPoints, 175);
    table.reset();
    expect(table.rankingPoints, 175);
    final old = table.toJson()..remove('rankingPoints');
    expect(TableState.fromJson(old).rankingPoints, 0);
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
      ..level = AiLevel.legend
      ..cardPack = CardPack.large
      ..backdrop = Backdrop.night
      ..look = TableLook.raffia
      ..language = Language.english
      ..maxScore = 450
      ..results = [const GameResult(id: 1, user: 0, comp: 310)];
    final copy = TableState.fromJson(
      jsonDecode(jsonEncode(table.toJson())) as Map<String, dynamic>,
    );
    expect(copy.toJson(), table.toJson());
    expect(copy.results.single.percent, isNull);
  });

  test('a table saved before the card packs still opens', () {
    final old = TableState().toJson()
      ..remove('cardPack')
      ..remove('backdrop')
      ..remove('look')
      ..remove('language');
    expect(TableState.fromJson(old).cardPack, CardPack.casino);
    expect(TableState.fromJson(old).language, Language.french);
  });

  group('selection', () {
    test('keeps the order, and plays it card after card', () {
      final e = engineWith(
        mine: [103, 101, 201, 202, 208, 412],
        theirs: [213, 313],
        top: 105,
      );
      for (final id in [101, 201, 202, 208]) {
        expect(e.toggleSelection(c(id)), isTrue);
      }
      expect(e.selection, cards([101, 201, 202, 208]));
      // An eight ends the turn: nothing can follow it, and a card that could
      // not stand in its place is refused.
      expect(e.toggleSelection(c(103)), isFalse);
      expect(e.toggleSelection(c(412)), isFalse);

      final played = <PlayingCard>[];
      e.playNextSelected();
      while (e.phase != Phase.choosingSuit) {
        if (played.isEmpty || played.last != e.discard.first) {
          played.add(e.discard.first);
        }
        e.phase == Phase.userTurn ? e.playNextSelected() : e.completeStep();
      }
      expect(played, cards([101, 201, 202]));
      expect(e.discard.first, c(208));
      expect(e.oppHand, hasLength(4));
      expect(e.isPlayingSelection, isFalse);
      expect(e.selection, isEmpty);
    });

    test('a card that cannot follow replaces the last one', () {
      final e = engineWith(mine: [101, 103, 104, 412], theirs: [213], top: 105);
      e
        ..toggleSelection(c(101))
        ..toggleSelection(c(103));
      expect(e.toggleSelection(c(104)), isTrue);
      expect(e.selection, cards([101, 104]));
      expect(e.toggleSelection(c(412)), isFalse);
      expect(e.selection, cards([101, 104]));
    });

    test('taking a card out drops those that no longer follow', () {
      final e = engineWith(mine: [101, 201, 202, 203], theirs: [213], top: 105);
      for (final id in [101, 201, 202]) {
        e.toggleSelection(c(id));
      }
      e.toggleSelection(c(202));
      expect(e.selection, cards([101, 201]));
      e
        ..toggleSelection(c(202))
        ..toggleSelection(c(101));
      expect(e.selection, isEmpty);
    });
  });

  group('cards of the same rank', () {
    test('can all be played in one turn, or kept', () {
      final e = engineWith(
        mine: [106, 206, 306, 109],
        theirs: [213, 313],
        top: 105,
      );
      expect(e.canRelease, isFalse);
      e.playUserCard(c(106));
      expect(e.phase, Phase.userTurn);
      expect(e.followRank, 6);
      // Only another 6 can be added, and drawing is not possible.
      expect(e.canPlay(c(109)), isFalse);
      expect(e.canDraw, isFalse);
      e.playUserCard(c(206));
      expect(e.canRelease, isTrue);
      e.release();
      expect(e.myHand, cards([306, 109]));
      expect(e.validSuit, Suit.diamond);
      expect(e.followRank, isNull);
      expect(e.phase, isNot(Phase.userTurn));
    });

    test('can be selected together and win the hand', () {
      final e = engineWith(mine: [101, 106, 206, 306], theirs: [213], top: 105);
      for (final id in [101, 106, 306, 206]) {
        expect(e.toggleSelection(c(id)), isTrue);
      }
      for (var i = 0; i < 4; i++) {
        e.playNextSelected();
      }
      expect(e.phase, Phase.handOver);
      expect(e.userWonHand, isTrue);
    });

    test('eights ask for the suit once, at the end', () {
      for (final release in [true, false]) {
        final e = engineWith(mine: [108, 208, 109], theirs: [213], top: 305);
        e.playUserCard(c(108));
        expect(e.phase, Phase.userTurn);
        release ? e.release() : e.playUserCard(c(208));
        expect(e.phase, Phase.choosingSuit);
      }
    });

    test('the computer plays them together too', () {
      final e = engineWith(
        mine: [412, 104],
        theirs: [106, 206, 313],
        top: 105,
        table: TableState()..level = AiLevel.advanced,
      );
      e.playUserCard(c(104));
      expect(e.movingCard, c(106));
      e.completeStep();
      expect(e.movingCard, c(206));
      e.completeStep();
      expect(e.phase, Phase.userTurn);
    });
  });

  test('the user may stop after an ace, but not before playing', () {
    final e = engineWith(mine: [101, 103, 412], theirs: [213], top: 105);
    expect(e.canRelease, isFalse);
    e.playUserCard(c(101));
    expect(e.canRelease, isTrue);
    e.release();
    expect(e.myHand, cards([103, 412]));
    expect(e.phase, isNot(Phase.userTurn));
  });

  test('a professional finishes in one turn when it can', () {
    expect(
      finishingCard([103, 201, 101], 100, 5, requested: false),
      isNull, // 201 must come first but does not fit
    );
    expect(finishingCard([203, 201, 101], 100, 5, requested: false), 101);
    expect(finishingCard([103, 203, 403], 100, 5, requested: false), 103);
  });

  test('the best levels always choose a legal card', () {
    final random = Random(3);
    for (var n = 0; n < 300; n++) {
      final deck = PlayingCard.fullDeck()..shuffle(random);
      final ids = [for (final x in deck) x.id];
      final top = deck[20];
      final view = TableView(
        hand: ids.sublist(0, 1 + n % 9),
        suit: top.suit,
        rank: top.rank,
        suitWasRequested: false,
        otherCount: 1 + n % 7,
        discard: [top.id],
        missingSuit: Suit.club,
        missingRank: 4,
        otherNewCards: n % 3,
      );
      bool legal(int id) => fits(id, top.suit, top.rank);
      for (final level in [
        AiLevel.professional,
        AiLevel.master,
        if (n < 60) AiLevel.legend,
      ]) {
        final card = Ai.choose(view, level, random);
        expect(card == null, !view.hand.any(legal));
        if (card != null) {
          expect(view.hand, contains(card.id));
          expect(legal(card.id), isTrue);
        }
      }
    }
  });

  test('thousands of random hands always finish with all 54 cards', () {
    final random = Random(7);
    for (var n = 0; n < 3000; n++) {
      final table = TableState()
        // The two levels that imagine whole hands are slower: fewer of them.
        ..level = n % 50 == 0
            ? AiLevel.values[5 + n ~/ 50 % 2]
            : AiLevel.values[n % 5]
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
            if (e.canRelease && random.nextInt(4) == 0) {
              e.release();
            } else if (playable.isEmpty) {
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
