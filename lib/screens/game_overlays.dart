import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/playing_card.dart';
import '../table3d/components.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';

/// A player at the edge of the table: name, score, and how far the limit is.
class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.icon,
    required this.name,
    required this.score,
    required this.limit,
    required this.active,
    this.detail,
  });

  final IconData icon;
  final String name;
  final String? detail;
  final int score;
  final int limit;

  /// Whether this player is the one to play.
  final bool active;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    height: 46,
    padding: const EdgeInsets.only(left: 4, right: 14),
    decoration: BoxDecoration(
      color: const Color(0xE63B1F0E),
      borderRadius: BorderRadius.circular(23),
      border: Border.all(
        color: active ? Palette.gold : Palette.wood,
        width: 2.5,
      ),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: active ? Palette.gold : Palette.wood,
          child: Icon(
            icon,
            size: 22,
            color: active ? Palette.ink : Palette.card,
          ),
        ),
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 96),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: Fonts.display(17)),
                if (detail != null)
                  Text(
                    detail!,
                    style: Fonts.body(
                      13,
                      color: Palette.cardDim,
                    ).copyWith(height: 1.1),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: ScoreBar(value: score / limit)),
        const SizedBox(width: 10),
        Text('$score', style: Fonts.display(20, color: Palette.gold)),
        Text(' / $limit', style: Fonts.body(13, color: Palette.cardDim)),
      ],
    ),
  );
}

/// The number of cards in a hand.
class CardCount extends StatelessWidget {
  const CardCount(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$count cartes',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 11, 3),
      decoration: BoxDecoration(
        color: const Color(0xB30D1512),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          const Icon(Icons.style_rounded, size: 17, color: Palette.cardDim),
          Text('$count', style: Fonts.display(18)),
        ],
      ),
    ),
  );
}

/// Shown while the user may play.
class TurnSign extends StatelessWidget {
  const TurnSign({super.key, this.followRank, this.drawn = false});

  /// Whether the card just drawn can be played.
  final bool drawn;

  /// Set when only cards of this rank can be added.
  final int? followRank;

  String get _text => switch (followRank) {
    null when drawn => 'Jouez-la ou passez',
    null => 'À vous de jouer',
    11 => 'Encore un valet ?',
    12 => 'Encore une dame ?',
    13 => 'Encore un roi ?',
    final rank => 'Encore un $rank ?',
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xB30D1512),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Palette.gold, width: 2),
    ),
    child: Text(_text, style: Fonts.display(17, color: Palette.gold)),
  );
}

/// Plays the selected cards.
class PlayButton extends StatelessWidget {
  const PlayButton({super.key, required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => GameButton(
    onPressed: onPressed,
    height: 46,
    padding: const EdgeInsets.symmetric(horizontal: 26),
    child: Text(count == 1 ? 'Jouer' : 'Jouer ($count)'),
  );
}

class SuitIcon extends StatelessWidget {
  const SuitIcon(this.suit, {super.key});

  final int suit;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _SuitPainter(suit));
}

class _SuitPainter extends CustomPainter {
  const _SuitPainter(this.suit);

  final int suit;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..translate(size.width / 2, size.height / 2)
    ..scale(size.shortestSide)
    ..drawPath(suitPath(suit), Paint()..color = suitColor(suit));

  @override
  bool shouldRepaint(_SuitPainter old) => old.suit != suit;
}

/// Shown after the user plays an eight.
class SuitChooser extends StatelessWidget {
  const SuitChooser({super.key, required this.onChosen});

  final ValueChanged<int> onChosen;

  static const _names = {
    Suit.heart: 'Cœur',
    Suit.diamond: 'Carreau',
    Suit.club: 'Trèfle',
    Suit.spade: 'Pique',
  };

  @override
  Widget build(BuildContext context) => GameDialog(
    title: 'Choisissez la couleur',
    children: [
      for (final row in const [
        [Suit.heart, Suit.diamond],
        [Suit.club, Suit.spade],
      ])
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          child: Row(
            spacing: 10,
            children: [for (final suit in row) Expanded(child: _choice(suit))],
          ),
        ),
    ],
  );

  Widget _choice(int suit) => Semantics(
    button: true,
    child: GestureDetector(
      key: ValueKey('suit-$suit'),
      onTap: () {
        onChosen(suit);
      },
      child: Container(
        height: 104,
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: const Border(
            bottom: BorderSide(color: Color(0xFFB9B3A4), width: 5),
          ),
        ),
        child: Column(
          spacing: 4,
          children: [
            Expanded(child: SuitIcon(suit)),
            Text(
              _names[suit]!,
              style: Fonts.display(17, color: suitColor(suit)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The result of a hand or of the whole game.
class HandOverPanel extends StatelessWidget {
  const HandOverPanel({
    super.key,
    required this.won,
    required this.gameOver,
    required this.points,
    required this.myScore,
    required this.oppScore,
    required this.limit,
    required this.onContinue,
    required this.onQuit,
  });

  final bool won;
  final bool gameOver;
  final int points;
  final int myScore;
  final int oppScore;
  final int limit;
  final VoidCallback onContinue;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      GameDialog(
        title: switch ((gameOver, won)) {
          (true, true) => 'Partie gagnée !',
          (true, false) => 'Partie perdue',
          (false, true) => 'Manche gagnée !',
          (false, false) => 'Manche perdue',
        },
        children: [
          Text(
            won ? 'Vous gagnez $points points' : "L'ordi gagne $points points",
            textAlign: TextAlign.center,
            style: Fonts.body(18, strong: true),
          ),
          const SizedBox(height: 16),
          _score('Vous', myScore),
          const SizedBox(height: 8),
          _score('Ordi', oppScore),
          const SizedBox(height: 20),
          GameButton(
            onPressed: onContinue,
            height: 58,
            child: Text(
              gameOver ? 'Nouvelle partie' : 'Manche suivante',
              style: Fonts.display(23, color: Palette.ink),
            ),
          ),
          const SizedBox(height: 10),
          GameButton(
            look: ButtonLook.wood,
            height: 48,
            onPressed: onQuit,
            child: const Text('Menu'),
          ),
        ],
      ),
      if (gameOver && won && !MediaQuery.disableAnimationsOf(context))
        const Positioned.fill(child: IgnorePointer(child: _SuitRain())),
    ],
  );

  Widget _score(String name, int score) => Row(
    children: [
      SizedBox(width: 52, child: Text(name, style: Fonts.display(18))),
      Expanded(child: ScoreBar(value: score / limit, height: 14)),
      SizedBox(
        width: 52,
        child: Text(
          '$score',
          textAlign: TextAlign.right,
          style: Fonts.display(20, color: Palette.gold),
        ),
      ),
    ],
  );
}

/// Suits falling once over a won game.
class _SuitRain extends StatefulWidget {
  const _SuitRain();

  @override
  State<_SuitRain> createState() => _SuitRainState();
}

class _SuitRainState extends State<_SuitRain>
    with SingleTickerProviderStateMixin {
  late final _fall = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..forward();

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RainPainter(_fall));
}

class _RainPainter extends CustomPainter {
  _RainPainter(this.fall) : super(repaint: fall);

  final Animation<double> fall;

  static const _suits = [Suit.heart, Suit.diamond, Suit.club, Suit.spade];
  static const _colors = [Palette.gold, Palette.red, Palette.card];

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(5);
    for (var i = 0; i < 60; i++) {
      final x = random.nextDouble() * size.width;
      final delay = random.nextDouble() * 0.45;
      final side = 14 + random.nextDouble() * 14;
      final spin = (random.nextDouble() - 0.5) * 9;
      final t = (fall.value - delay) / 0.55;
      if (t <= 0 || t >= 1) continue;
      canvas
        ..save()
        ..translate(x + sin(t * 6 + i) * 14, t * (size.height + 60) - 30)
        ..rotate(t * spin)
        ..scale(side)
        ..drawPath(suitPath(_suits[i % 4]), Paint()..color = _colors[i % 3])
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => false;
}

/// What the player can do while the game waits.
class PausePanel extends StatelessWidget {
  const PausePanel({
    super.key,
    required this.onResume,
    required this.onHelp,
    required this.onQuit,
  });

  final VoidCallback onResume;
  final VoidCallback onHelp;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) => GameDialog(
    title: 'Pause',
    children: [
      GameButton(
        onPressed: onResume,
        height: 58,
        child: Text('Reprendre', style: Fonts.display(23, color: Palette.ink)),
      ),
      const SizedBox(height: 10),
      GameButton(
        look: ButtonLook.wood,
        onPressed: onHelp,
        child: const Text('Règles du jeu'),
      ),
      const SizedBox(height: 10),
      GameButton(
        look: ButtonLook.red,
        onPressed: onQuit,
        child: const Text('Quitter la manche'),
      ),
      const SizedBox(height: 12),
      Text(
        'Vos points sont gardés, mais cette manche sera redistribuée.',
        textAlign: TextAlign.center,
        style: Fonts.body(14, color: Palette.cardDim),
      ),
    ],
  );
}
