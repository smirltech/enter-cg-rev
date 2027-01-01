import 'dart:math';

import 'hand_simulator.dart';
import 'playing_card.dart';

/// Difficulty levels. Each one has its own strategy, and fixes how many cards
/// are dealt. They are saved by index: add new ones at the end.
enum AiLevel {
  rookie(3, 'Novice', 'Joue le plus souvent au hasard.'),
  beginner(4, 'Débutant', 'Se trompe encore de temps en temps.'),
  intermediate(5, 'Intermédiaire', 'Se débarrasse vite de ses jokers.'),
  advanced(6, 'Avancé', 'Attaque dès que possible avec ses 10 et ses 2.'),
  professional(
    7,
    'Professionnel',
    'Attaque, et voit quand il peut finir en un tour.',
  ),
  master(7, 'Maître', 'Imagine la suite de la manche avant de jouer.'),
  legend(7, 'Légende', 'Retient aussi les cartes qui vous manquent.');

  const AiLevel(this.startingHand, this.label, this.description);

  final int startingHand;
  final String label;
  final String description;
}

/// The computer player. No level ever sees the player's cards.
abstract final class Ai {
  /// How often a level plays at random, or forgets cards it could add.
  static double _mistakes(AiLevel level) => switch (level) {
    AiLevel.rookie => 0.6,
    AiLevel.beginner => 0.3,
    _ => 0.0,
  };

  /// The card to play, or null to draw or, if allowed, to end the turn.
  static PlayingCard? choose(TableView view, AiLevel level, Random random) {
    final drawn = view.drawn;
    if (drawn != null && level.index < AiLevel.master.index) {
      return random.nextDouble() < _mistakes(level) ? null : _card(drawn);
    }
    final follow = view.followRank;
    if (follow != null && level.index < AiLevel.master.index) {
      return random.nextDouble() < _mistakes(level)
          ? null
          : _card(sameRankCard(view.hand, follow));
    }
    switch (level) {
      case AiLevel.master || AiLevel.legend:
        return _card(_simulator(view, level, random).bestCard());
      case AiLevel.professional:
        final last = finishingCard(
          view.hand,
          view.suit,
          view.rank,
          requested: view.suitWasRequested,
        );
        return last != null ? _card(last) : _attack(view);
      default:
        if (random.nextDouble() < _mistakes(level)) {
          return _anyCard(view, random);
        }
        return choosePlay(
          view.hand.map(PlayingCard.fromId).toList(),
          suit: view.suit,
          rank: view.rank,
          level: level,
        );
    }
  }

  /// Like "Avancé".
  static PlayingCard? _attack(TableView view) => choosePlay(
    view.hand.map(PlayingCard.fromId).toList(),
    suit: view.suit,
    rank: view.rank,
    level: AiLevel.advanced,
  );

  /// The suit to ask for, once the eight is on the pile.
  static int chooseSuitFor(TableView view, AiLevel level, Random random) =>
      level.index >= AiLevel.master.index
      ? _simulator(view, level, random).bestSuit()
      : chooseSuit(view.hand.map(PlayingCard.fromId).toList());

  static PlayingCard? _card(int? id) =>
      id == null ? null : PlayingCard.fromId(id);

  static HandSimulator _simulator(
    TableView view,
    AiLevel level,
    Random random,
  ) => level == AiLevel.legend
      ? HandSimulator(view, random, samples: 150, remembers: true)
      : HandSimulator(view, random, samples: 60, remembers: false);

  static PlayingCard? _anyCard(TableView view, Random random) {
    final playable = [
      for (final c in view.hand)
        if (view.allows(c)) c,
    ];
    return playable.isEmpty
        ? null
        : _card(playable[random.nextInt(playable.length)]);
  }

  /// The choice of the first levels: an order of preference between groups of
  /// cards, as described in `ai_moves.txt` of the original project.
  static PlayingCard? choosePlay(
    List<PlayingCard> hand, {
    required int suit,
    required int rank,
    required AiLevel level,
  }) {
    bool isTwo(PlayingCard c) => c.rank == Rank.drawTwo;
    bool isTen(PlayingCard c) => c.rank == Rank.drawFour;
    bool isJoker(PlayingCard c) => c.isJoker;
    bool isEight(PlayingCard c) => c.isRequester;
    bool isPlain(PlayingCard c) => !isJoker(c) && !isEight(c);
    bool isQuiet(PlayingCard c) => isPlain(c) && !isTwo(c) && !isTen(c);

    final List<bool Function(PlayingCard)> preferences = switch (level) {
      AiLevel.rookie => [isQuiet, isTwo, isTen, isEight, isJoker],
      AiLevel.beginner => [isPlain, isEight, isJoker],
      AiLevel.intermediate => [isPlain, isJoker, isEight],
      AiLevel.advanced => [isTen, isTwo, isPlain, isJoker, isEight],
      _ => [isJoker, isTen, isTwo, isPlain, isEight],
    };

    for (final belongs in preferences) {
      // Like the original: the first match, but the last one when the choice
      // is free (any card on a joker, an eight or a joker on anything).
      final isFree =
          Rank.isJoker(rank) || belongs == isEight || belongs == isJoker;
      final candidates = isFree ? hand.reversed : hand;
      for (final card in candidates) {
        if (belongs(card) &&
            card.canBePlayedOn(
              rank: rank,
              suit: suit,
              // After an eight, only the requested suit counts.
              suitWasRequested: rank == Rank.requester,
            )) {
          return card;
        }
      }
    }
    return null;
  }

  /// The suit to ask for after an eight: the one the computer holds most of.
  /// Ties go to hearts, then diamonds, clubs and spades.
  static int chooseSuit(List<PlayingCard> hand) {
    int count(int suit) =>
        hand.where((c) => c.suit == suit && !c.isRequester).length;

    var best = Suit.heart;
    for (final suit in const [Suit.diamond, Suit.club, Suit.spade]) {
      if (count(suit) > count(best)) best = suit;
    }
    return best;
  }
}
