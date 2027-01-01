import 'dart:math';

import 'ai.dart';
import 'hand_simulator.dart';
import 'playing_card.dart';
import 'table_state.dart';

/// What the table is waiting for.
enum Phase {
  /// The user may play a card or draw one.
  userTurn,

  /// The user played an eight and must choose a suit.
  choosingSuit,

  /// The computer's card is on its way to the discard pile.
  oppPlaying,

  /// The computer draws one card because it cannot play.
  oppDrawing,

  /// The computer draws the cards imposed by the user.
  oppPenalty,

  /// The user draws one card because they cannot play.
  userDrawing,

  /// The user draws the cards imposed by the computer.
  userPenalty,

  /// Somebody has no cards left.
  handOver,
}

/// The rules, free of any drawing code.
///
/// Phases that need an animation stay put until the screen calls
/// [completeStep], once per card moved.
class GameEngine {
  GameEngine(this.table, {Random? random}) : _random = random ?? Random();

  final TableState table;
  final Random _random;

  /// For all piles, index 0 is the top card.
  final List<PlayingCard> deck = [];
  final List<PlayingCard> discard = [];
  final List<PlayingCard> myHand = [];
  final List<PlayingCard> oppHand = [];

  Phase phase = Phase.userTurn;
  int validRank = 0;
  int validSuit = 0;

  /// Suit asked for with an eight, null when the top card's own suit applies.
  int? requestedSuit;

  /// The computer's card while [phase] is [Phase.oppPlaying].
  PlayingCard? movingCard;

  /// Cards still to draw during a penalty phase.
  int penaltyLeft = 0;

  /// Points won in the hand that just ended.
  int handPoints = 0;

  /// Cards chosen by the user, in the order they will be played.
  final List<PlayingCard> selection = [];

  /// Whether the selected cards are being played one after the other.
  bool isPlayingSelection = false;

  /// What the computer learns when the user has to draw: nothing in their hand
  /// fitted this suit and rank. Cards received later are counted apart.
  int? _missingSuit;
  int? _missingRank;
  int _userNewCards = 0;

  bool get userWonHand => myHand.isEmpty;

  bool get _suitWasRequested => requestedSuit != null;

  /// Shuffles and deals a new hand, of [cards] cards instead of the number set
  /// by the level if given.
  void startHand({int? cards}) {
    deck
      ..clear()
      ..addAll(PlayingCard.fullDeck())
      ..shuffle(_random);
    discard.clear();
    myHand.clear();
    oppHand.clear();
    movingCard = null;
    requestedSuit = null;
    penaltyLeft = 0;
    handPoints = 0;
    clearSelection();
    _missingSuit = _missingRank = null;
    _userNewCards = 0;

    for (var i = 0; i < (cards ?? table.level.startingHand); i++) {
      _draw(myHand);
      _draw(oppHand);
    }
    _draw(discard);
    validRank = discard.first.rank;
    validSuit = discard.first.suit;

    table.myTurn ? _giveTurnToUser() : _computerPlays();
  }

  bool canPlay(PlayingCard card) =>
      phase == Phase.userTurn &&
      card.canBePlayedOn(
        rank: validRank,
        suit: validSuit,
        suitWasRequested: _suitWasRequested,
      );

  /// Drawing is only allowed without a matching card, an eight or a joker.
  bool get canDraw =>
      phase == Phase.userTurn &&
      !myHand.any(
        (c) =>
            c.suit == validSuit ||
            c.rank == validRank ||
            c.isRequester ||
            c.isJoker,
      );

  /// Plays a card of the user's hand. Returns false if the move is illegal.
  bool playUserCard(PlayingCard card) {
    if (!canPlay(card) || !myHand.remove(card)) return false;
    selection.remove(card);
    if (_userNewCards > 0 && _couldNotBeHeldBefore(card)) _userNewCards--;
    _putOnDiscard(card);

    if (myHand.isEmpty) {
      _endHand();
    } else if (card.isRequester) {
      phase = Phase.choosingSuit;
    } else if (Rank.penalty(card.rank) > 0) {
      penaltyLeft = Rank.penalty(card.rank);
      phase = Phase.oppPenalty;
    } else if (card.rank == Rank.stopper) {
      _giveTurnToUser();
    } else {
      _computerPlays();
    }
    return true;
  }

  bool _couldNotBeHeldBefore(PlayingCard card) =>
      _missingSuit != null &&
      (card.suit == _missingSuit ||
          card.rank == _missingRank ||
          card.isRequester ||
          card.isJoker);

  /// Whether [card] could be played right after the cards of [before].
  bool _canFollow(List<PlayingCard> before, PlayingCard card) {
    if (before.isEmpty) return canPlay(card);
    final last = before.last;
    return last.keepsTurn &&
        card.canBePlayedOn(
          rank: last.rank,
          suit: last.suit,
          suitWasRequested: false,
        );
  }

  /// Adds [card] to the selection, or takes it out.
  ///
  /// A card that cannot follow the last one takes its place if it can.
  /// Returns false when the card has no place in the selection.
  bool toggleSelection(PlayingCard card) {
    if (phase != Phase.userTurn || isPlayingSelection) return false;
    final index = selection.indexOf(card);
    if (index >= 0) {
      // The cards after it stay as long as they still follow each other.
      final after = selection.sublist(index + 1);
      selection.length = index;
      for (final next in after) {
        if (!_canFollow(selection, next)) break;
        selection.add(next);
      }
      return true;
    }
    if (_canFollow(selection, card)) {
      selection.add(card);
      return true;
    }
    if (selection.isEmpty) return false;
    final shorter = selection.sublist(0, selection.length - 1);
    if (!_canFollow(shorter, card)) return false;
    selection.last = card;
    return true;
  }

  void clearSelection() {
    selection.clear();
    isPlayingSelection = false;
  }

  /// Plays the next selected card. Call it again each time the turn comes back
  /// while [isPlayingSelection] is true.
  void playNextSelected() {
    if (selection.isEmpty) return;
    isPlayingSelection = true;
    if (!playUserCard(selection.first)) clearSelection();
    if (selection.isEmpty) isPlayingSelection = false;
  }

  void requestSuit(int suit) {
    assert(phase == Phase.choosingSuit);
    validSuit = requestedSuit = suit;
    _computerPlays();
  }

  /// Starts drawing a card. Returns false if the user holds a valid move.
  bool drawForUser() {
    if (!canDraw) return false;
    clearSelection();
    _missingSuit = validSuit;
    _missingRank = validRank;
    _userNewCards = 0;
    phase = Phase.userDrawing;
    return true;
  }

  /// Applies the card movement that the screen has just finished showing.
  void completeStep() {
    switch (phase) {
      case Phase.oppPlaying:
        _finishComputerPlay();
      case Phase.oppDrawing:
        _draw(oppHand);
        _giveTurnToUser();
      case Phase.oppPenalty:
        _draw(oppHand);
        if (--penaltyLeft == 0) _giveTurnToUser();
      case Phase.userDrawing:
        _userNewCards++;
        _draw(myHand);
        _computerPlays();
      case Phase.userPenalty:
        _userNewCards++;
        _draw(myHand);
        if (--penaltyLeft == 0) _computerPlays();
      case Phase.userTurn || Phase.choosingSuit || Phase.handOver:
        break;
    }
  }

  /// Closes a finished hand: records the game if the limit was reached and
  /// lets the winner start the next hand.
  void closeHand() {
    assert(phase == Phase.handOver);
    if (table.isGameOver) {
      table.results.add(
        GameResult(
          id: table.results.length + 1,
          user: table.myScore,
          comp: table.oppScore,
        ),
      );
      table.myScore = 0;
      table.oppScore = 0;
    }
    table.myTurn = userWonHand;
  }

  /// Moves the last card to the front, or the first to the back.
  void rotateHand({required bool right}) {
    if (myHand.length < 2) return;
    right
        ? myHand.insert(0, myHand.removeLast())
        : myHand.add(myHand.removeAt(0));
  }

  void _giveTurnToUser() {
    table.myTurn = true;
    phase = Phase.userTurn;
  }

  /// Everything the computer may use to decide.
  TableView get _computerView => TableView(
    hand: [for (final c in oppHand) c.id],
    suit: validSuit,
    rank: validRank,
    suitWasRequested: _suitWasRequested,
    otherCount: myHand.length,
    discard: [for (final c in discard.reversed) c.id],
    missingSuit: _missingSuit,
    missingRank: _missingRank,
    otherNewCards: _userNewCards,
  );

  void _computerPlays() {
    table.myTurn = false;
    final card = Ai.choose(_computerView, table.level, _random);
    if (card == null) {
      phase = Phase.oppDrawing;
      return;
    }
    oppHand.remove(card);
    movingCard = card;
    phase = Phase.oppPlaying;
  }

  void _finishComputerPlay() {
    final card = movingCard!;
    movingCard = null;
    _putOnDiscard(card);

    if (oppHand.isEmpty) {
      _endHand();
    } else if (card.isRequester) {
      validSuit = requestedSuit = Ai.chooseSuitFor(
        _computerView,
        table.level,
        _random,
      );
      _giveTurnToUser();
    } else if (Rank.penalty(card.rank) > 0) {
      penaltyLeft = Rank.penalty(card.rank);
      phase = Phase.userPenalty;
    } else if (card.rank == Rank.stopper) {
      _computerPlays();
    } else {
      _giveTurnToUser();
    }
  }

  void _putOnDiscard(PlayingCard card) {
    discard.insert(0, card);
    validRank = card.rank;
    validSuit = card.suit;
    requestedSuit = null;
  }

  /// Moves the top card to [pile]; an emptied deck is refilled with the
  /// discard pile, except its top card. Does nothing if no card is left.
  void _draw(List<PlayingCard> pile) {
    if (deck.isNotEmpty) pile.insert(0, deck.removeAt(0));
    if (deck.isEmpty && discard.length > 1) {
      deck.addAll(discard.skip(1));
      discard.removeRange(1, discard.length);
      deck.shuffle(_random);
    }
  }

  void _endHand() {
    int total(List<PlayingCard> hand) =>
        hand.fold(0, (sum, c) => sum + c.score);

    final mine = total(oppHand);
    final theirs = total(myHand);
    table.myScore += mine;
    table.oppScore += theirs;
    handPoints = mine + theirs;
    if (userWonHand && table.myScore >= table.maxScore) table.wins++;
    if (!userWonHand && table.oppScore >= table.maxScore) table.losses++;
    phase = Phase.handOver;
  }
}
