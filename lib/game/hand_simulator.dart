import 'dart:math';

/// What the computer may fairly know: its own cards and what everybody at the
/// table has seen. The player's cards are never part of it.
///
/// Cards are ids (suit + rank) to keep the simulations quick.
class TableView {
  const TableView({
    required this.hand,
    required this.suit,
    required this.rank,
    required this.suitWasRequested,
    required this.otherCount,
    required this.discard,
    this.missingSuit,
    this.missingRank,
    this.otherNewCards = 0,
  });

  final List<int> hand;
  final int suit;
  final int rank;
  final bool suitWasRequested;

  /// Number of cards held by the other player.
  final int otherCount;
  final List<int> discard;

  /// Top of the pile the last time the other player had to draw: nothing they
  /// held then could be played on it.
  final int? missingSuit;
  final int? missingRank;

  /// Cards the other player received since then, which can be anything.
  final int otherNewCards;
}

int rankOf(int card) => card % 100;
int suitOf(int card) => card - card % 100;

bool _isWild(int rank) => rank == 8 || rank > 13;

/// The other player draws and the turn is kept, or is simply kept (ace).
bool keepsTurn(int card) => switch (rankOf(card)) {
  1 || 2 || 10 || 14 || 15 => true,
  _ => false,
};

int penaltyOf(int card) => switch (rankOf(card)) {
  2 => 2,
  10 => 4,
  14 || 15 => 5,
  _ => 0,
};

int pointsOf(int card) => switch (rankOf(card)) {
  8 => 25,
  14 || 15 => 50,
  11 || 12 || 13 => 10,
  final r => r,
};

bool fits(int card, int suit, int rank, {bool requested = false}) =>
    _isWild(rankOf(card)) ||
    rank > 13 ||
    suitOf(card) == suit ||
    (!requested && rankOf(card) == rank);

/// The suit held most often, the best one to ask for with an eight.
int mostHeldSuit(List<int> hand) {
  var best = 300;
  var bestCount = -1;
  for (final suit in const [300, 200, 100, 400]) {
    var count = 0;
    for (final c in hand) {
      if (suitOf(c) == suit && rankOf(c) != 8) count++;
    }
    if (count > bestCount) {
      best = suit;
      bestCount = count;
    }
  }
  return best;
}

/// The first card of a chain that empties [hand] in one turn, if there is one:
/// cards that keep the turn, then any last card.
int? finishingCard(
  List<int> hand,
  int suit,
  int rank, {
  required bool requested,
}) {
  // All the cards but one must keep the turn.
  if (hand.where((c) => !keepsTurn(c)).length > 1) return null;
  final left = List.of(hand);

  bool finishes(int s, int r) {
    if (left.isEmpty) return true;
    for (var i = 0; i < left.length; i++) {
      final c = left[i];
      if (!fits(c, s, r) || (!keepsTurn(c) && left.length > 1)) continue;
      left.removeAt(i);
      final found = finishes(suitOf(c), rankOf(c));
      left.insert(i, c);
      if (found) return true;
    }
    return false;
  }

  for (final c in hand) {
    if (!fits(c, suit, rank, requested: requested)) continue;
    if (!keepsTurn(c) && hand.length > 1) continue;
    left.remove(c);
    final found = finishes(suitOf(c), rankOf(c));
    left
      ..clear()
      ..addAll(hand);
    if (found) return c;
  }
  return null;
}

/// A simple but sound choice: attack, keep eights and jokers for later, and
/// stay in a suit that can be followed.
int? soundChoice(
  List<int> hand,
  int suit,
  int rank, {
  required bool requested,
  required int otherCount,
}) {
  int? best;
  var bestValue = -1;
  for (final c in hand) {
    if (!fits(c, suit, rank, requested: requested)) continue;
    final r = rankOf(c);
    var v = switch (r) {
      10 => 60,
      2 => 55,
      1 => 50,
      14 || 15 => otherCount <= 3 ? 70 : 20,
      8 => 10,
      _ => 30 + pointsOf(c) ~/ 4,
    };
    if (r != 8 && r < 14) {
      // Prefer cards followed by others of the same suit.
      for (final o in hand) {
        if (suitOf(o) == suitOf(c)) v++;
      }
    }
    if (v > bestValue) {
      best = c;
      bestValue = v;
    }
  }
  return best;
}

/// Imagines many possible hands for the other player, plays each of them to
/// the end, and keeps the move with the best average result.
class HandSimulator {
  HandSimulator(
    this.view,
    this.random, {
    required this.samples,
    required this.remembers,
  });

  final TableView view;
  final Random random;

  /// Number of hands to imagine.
  final int samples;

  /// Whether to use what the other player's draws reveal.
  final bool remembers;

  /// Slow phones stop here, with the hands imagined so far.
  static const _limit = Duration(milliseconds: 150);

  /// Winning counts for this much, on top of the points.
  static const _winBonus = 50.0;

  static final _allCards = [
    for (final suit in const [100, 200, 300, 400])
      for (var rank = 1; rank <= 13; rank++) suit + rank,
    514,
    515,
  ];

  late final List<int> _unseen = [
    for (final c in _allCards)
      if (!view.hand.contains(c) && !view.discard.contains(c)) c,
  ];

  int? bestCard() {
    final options = [
      for (final c in view.hand)
        if (fits(c, view.suit, view.rank, requested: view.suitWasRequested)) c,
    ];
    if (options.isEmpty) return null;
    if (options.length == 1) return options.first;
    return _best<int>(options, (sim, card) => sim.play(0, card));
  }

  /// After an eight already on the pile.
  int bestSuit() => _best<int>(const [300, 200, 100, 400], (sim, suit) {
    sim
      ..suit = suit
      ..rank = 8
      ..requested = true
      ..player = 1;
  });

  T _best<T>(List<T> options, void Function(_Sim, T) start) {
    final totals = List.filled(options.length, 0.0);
    final watch = Stopwatch()..start();
    for (var n = 0; n < samples && watch.elapsed < _limit; n++) {
      // Every option faces the same imagined cards: a fairer comparison.
      final (other, deck) = _imagine();
      for (var i = 0; i < options.length; i++) {
        final sim = _Sim(
          [List.of(view.hand), List.of(other)],
          List.of(deck),
          List.of(view.discard),
          view.suit,
          view.rank,
          view.suitWasRequested,
        );
        start(sim, options[i]);
        totals[i] += sim.finish();
      }
    }
    var best = 0;
    for (var i = 1; i < options.length; i++) {
      if (totals[i] > totals[best]) best = i;
    }
    return options[best];
  }

  (List<int>, List<int>) _imagine() {
    final pool = List.of(_unseen)..shuffle(random);
    final other = <int>[];
    final suit = remembers ? view.missingSuit : null;
    if (suit != null) {
      // Old cards cannot be ones the player would have been able to play.
      final old = max(0, view.otherCount - view.otherNewCards);
      for (var i = pool.length - 1; i >= 0 && other.length < old; i--) {
        final c = pool[i];
        if (suitOf(c) == suit ||
            rankOf(c) == view.missingRank ||
            _isWild(rankOf(c))) {
          continue;
        }
        other.add(c);
        pool.removeAt(i);
      }
    }
    while (other.length < view.otherCount && pool.isNotEmpty) {
      other.add(pool.removeLast());
    }
    return (other, pool);
  }
}

/// A quick copy of the rules. Player 0 is the computer.
class _Sim {
  _Sim(
    this.hands,
    this.deck,
    this.discard,
    this.suit,
    this.rank,
    this.requested,
  );

  final List<List<int>> hands;
  final List<int> deck;
  final List<int> discard;
  int suit;
  int rank;
  bool requested;
  int player = 0;
  int? winner;

  void play(int who, int card) {
    final hand = hands[who]..remove(card);
    discard.add(card);
    suit = suitOf(card);
    rank = rankOf(card);
    requested = false;
    if (hand.isEmpty) {
      winner = who;
      return;
    }
    if (rank == 8) {
      suit = mostHeldSuit(hand);
      requested = true;
    }
    for (var n = penaltyOf(card); n > 0; n--) {
      draw(1 - who);
    }
    player = keepsTurn(card) ? who : 1 - who;
  }

  void draw(int who) {
    if (deck.isNotEmpty) hands[who].add(deck.removeLast());
    if (deck.isEmpty && discard.length > 1) {
      final top = discard.removeLast();
      deck.addAll(discard);
      discard
        ..clear()
        ..add(top);
    }
  }

  /// Plays on with a simple but sound strategy for both sides, and returns
  /// the points won (or lost) by the computer.
  double finish() {
    for (var turn = 0; turn < 60 && winner == null; turn++) {
      final card = soundChoice(
        hands[player],
        suit,
        rank,
        requested: requested,
        otherCount: hands[1 - player].length,
      );
      if (card == null) {
        draw(player);
        player = 1 - player;
      } else {
        play(player, card);
      }
    }
    int total(List<int> h) => h.fold(0, (sum, c) => sum + pointsOf(c));
    if (winner == 0) return HandSimulator._winBonus + total(hands[1]);
    if (winner == 1) return -HandSimulator._winBonus - total(hands[0]);
    return (total(hands[1]) - total(hands[0])) * 0.3;
  }
}
