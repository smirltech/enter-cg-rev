import 'package:material_ui/material_ui.dart';

import '../game/playing_card.dart';
import '../table3d/components.dart';
import '../widgets/palette.dart';

const _textShadow = [Shadow(offset: Offset(1.5, 1.5), blurRadius: 1)];

/// A framed label with a score or a statistic.
class ScoreChip extends StatelessWidget {
  const ScoreChip(this.text, {super.key, this.scale = 1});

  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    decoration: BoxDecoration(
      color: Palette.chipFill,
      border: Border.all(color: Palette.white),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 15 * scale,
        color: Palette.white,
        fontWeight: FontWeight.bold,
        fontStyle: FontStyle.italic,
        shadows: _textShadow,
      ),
    ),
  );
}

/// The number of cards in a hand.
class CardCount extends StatelessWidget {
  const CardCount(this.count, {super.key, this.scale = 1});

  final int count;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
    decoration: BoxDecoration(border: Border.all(color: Palette.red)),
    child: Text(
      '- $count -',
      style: TextStyle(
        fontSize: 15 * scale,
        color: Palette.white,
        fontWeight: FontWeight.bold,
        fontStyle: FontStyle.italic,
        shadows: _textShadow,
      ),
    ),
  );
}

/// Plays the selected cards.
class PlayButton extends StatelessWidget {
  const PlayButton({super.key, required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: Palette.gold,
      foregroundColor: Palette.black,
      elevation: 4,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      minimumSize: const Size(0, 42),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
    child: Text(count == 1 ? 'Jouer' : 'Jouer ($count)'),
  );
}

class SuitIcon extends StatelessWidget {
  const SuitIcon(this.suit, {super.key});

  final int suit;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.infinite,
    painter: _SuitPainter(suit),
    child: Semantics(
      label: switch (suit) {
        Suit.heart => 'Cœurs',
        Suit.diamond => 'Carreaux',
        Suit.club => 'Trèfles',
        _ => 'Piques',
      },
    ),
  );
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

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black54,
    child: Center(
      child: Container(
        color: Palette.suitDialog,
        padding: const EdgeInsets.all(10),
        margin: const EdgeInsets.all(8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choisissez une couleur:',
                style: TextStyle(
                  fontSize: 22,
                  color: Palette.suitDialogText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  for (final suit in const [
                    Suit.heart,
                    Suit.diamond,
                    Suit.club,
                    Suit.spade,
                  ])
                    GestureDetector(
                      key: ValueKey('suit-$suit'),
                      onTap: () => onChosen(suit),
                      child: Container(
                        width: 70,
                        height: 70,
                        padding: const EdgeInsets.all(14),
                        color: Palette.white,
                        child: SuitIcon(suit),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The message at the end of a hand, with its blinking invitation.
class HandOverPanel extends StatefulWidget {
  const HandOverPanel({
    super.key,
    required this.message,
    required this.onContinue,
  });

  final String message;
  final VoidCallback onContinue;

  @override
  State<HandOverPanel> createState() => _HandOverPanelState();
}

class _HandOverPanelState extends State<HandOverPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    TextStyle style(double size) => TextStyle(
      fontSize: size,
      color: Palette.blue,
      fontWeight: FontWeight.bold,
      fontStyle: FontStyle.italic,
    );
    return GestureDetector(
      onTap: widget.onContinue,
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Palette.panelFill,
          border: Border.all(color: Palette.red, width: 1.5),
          borderRadius: BorderRadius.circular(5),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('TERMINÉ', style: style(30)),
                const Divider(color: Palette.black, height: 4, thickness: 1),
                Text(widget.message, style: style(20)),
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: _blink,
                  builder: (_, child) => Opacity(
                    opacity: _blink.value < 0.6 ? 1 : 0,
                    child: child,
                  ),
                  child: Text('Touche pour Continuer', style: style(20)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
