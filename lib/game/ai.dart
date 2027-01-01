import 'playing_card.dart';

/// Difficulty levels. Each one also fixes how many cards are dealt.
enum AiLevel {
  rookie(3),
  beginner(4),
  intermediate(5),
  advanced(6),
  professional(7);

  const AiLevel(this.startingHand);

  final int startingHand;
}

/// The computer player. Each level is an order of preference between groups
/// of cards, as described in `ai_moves.txt` of the original project.
abstract final class Ai {
  /// The card to play from [hand], or null when the computer must draw.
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
      AiLevel.professional => [isJoker, isTen, isTwo, isPlain, isEight],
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
