/// The special ranks of the game.
abstract final class Rank {
  /// Ace: the other player is skipped, so you play again.
  static const stopper = 1;

  /// The other player draws two cards.
  static const drawTwo = 2;

  /// Eight: playable on anything, lets you ask for a suit.
  static const requester = 8;

  /// Ten: the other player draws four cards.
  static const drawFour = 10;

  /// Jokers: playable on anything, the other player draws five cards.
  static const jokerBlack = 14;
  static const jokerColor = 15;

  static bool isJoker(int rank) => rank == jokerBlack || rank == jokerColor;

  /// How many cards the other player must draw when [rank] is played.
  static int penalty(int rank) => switch (rank) {
    drawTwo => 2,
    drawFour => 4,
    jokerBlack || jokerColor => 5,
    _ => 0,
  };
}

/// Suits, in the row order of the card sheet.
abstract final class Suit {
  static const club = 100;
  static const diamond = 200;
  static const heart = 300;
  static const spade = 400;

  /// Jokers sit on a fifth row and belong to no real suit.
  static const joker = 500;
}

class PlayingCard {
  const PlayingCard(this.suit, this.rank);

  PlayingCard.fromId(int id) : this(id - id % 100, id % 100);

  final int suit;
  final int rank;

  int get id => suit + rank;

  bool get isJoker => Rank.isJoker(rank);
  bool get isRequester => rank == Rank.requester;

  /// Whether the same player goes on after this card.
  bool get keepsTurn => rank == Rank.stopper || Rank.penalty(rank) > 0;

  /// Position of the face on the card sheet.
  int get sheetColumn => isJoker ? rank - 14 : rank - 1;
  int get sheetRow => suit ~/ 100 - 1;

  /// Points given to the winner when this card is left in the loser's hand.
  int get score => switch (rank) {
    Rank.requester => 25,
    Rank.jokerBlack || Rank.jokerColor => 50,
    11 || 12 || 13 => 10,
    _ => rank,
  };

  bool canBePlayedOn({
    required int rank,
    required int suit,
    required bool suitWasRequested,
  }) {
    if (isRequester || isJoker || Rank.isJoker(rank)) return true;
    if (this.suit == suit) return true;
    return !suitWasRequested && this.rank == rank;
  }

  /// The 52 cards plus the two jokers.
  static List<PlayingCard> fullDeck() => [
    for (final suit in const [Suit.club, Suit.diamond, Suit.heart, Suit.spade])
      for (var rank = 1; rank <= 13; rank++) PlayingCard(suit, rank),
    const PlayingCard(Suit.joker, Rank.jokerBlack),
    const PlayingCard(Suit.joker, Rank.jokerColor),
  ];

  @override
  bool operator ==(Object other) => other is PlayingCard && other.id == id;

  @override
  int get hashCode => id;

  @override
  String toString() => 'PlayingCard($id)';
}
