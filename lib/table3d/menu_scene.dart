import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

import '../game/playing_card.dart';
import 'camera.dart';
import 'card_art.dart';
import 'components.dart';
import 'pose.dart';

/// The table of the game behind the menu. The royal flush of the original logo
/// comes out of the deck, then sways gently.
class MenuScene extends StatefulWidget {
  const MenuScene({super.key});

  @override
  State<MenuScene> createState() => _MenuSceneState();
}

class _MenuSceneState extends State<MenuScene> with TickerProviderStateMixin {
  late final _deal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _deal.value = 1;
      _sway.stop();
    } else if (!_sway.isAnimating) {
      _deal.forward();
      _sway.repeat();
    }
  }

  @override
  void dispose() {
    _deal.dispose();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _ScenePainter(_deal, _sway),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.deal, this.sway)
    : super(repaint: Listenable.merge([deal, sway]));

  final Animation<double> deal;
  final Animation<double> sway;
  final _camera = TableCamera();

  static const _cards = [
    PlayingCard(Suit.spade, 10),
    PlayingCard(Suit.spade, 11),
    PlayingCard(Suit.spade, 12),
    PlayingCard(Suit.spade, 13),
    PlayingCard(Suit.spade, 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    _camera.resize(size);
    drawBackdrop(canvas, size);
    drawTable(canvas, _camera);

    Pose deck(int i) =>
        Pose.flat(Vector3(0, i * 0.011, -1.1), faceUp: false, roll: 0.1);
    drawShadow(canvas, _camera, deck(0));
    drawBlock(canvas, _camera, 20, deck);
    drawCard(canvas, _camera, deck(19), null);

    final breath = sin(sway.value * 2 * pi);
    for (final (i, card) in _cards.indexed) {
      final start = i * 0.13;
      final t = Curves.easeInOutCubic.transform(
        ((deal.value - start) / 0.48).clamp(0, 1),
      );
      if (t == 0) continue;
      final bend = (i - 2) / 2;
      // On tall screens the cards may be larger without reaching the buttons.
      final reach = min(size.width, size.height * 0.5);
      final at = Offset(
        size.width / 2 + bend * reach * 0.23,
        size.height * 0.475 +
            bend * bend * reach * 0.06 +
            breath * (2 + bend.abs() * 2),
      );
      final pose = Pose.looking(
        _camera.unproject(at, 5.2 * size.width / reach - i * 0.02),
        normal: _camera.forward * -1,
        up: _camera.up,
        roll: -bend * 0.36 - breath * bend * 0.02,
      );
      drawCard(canvas, _camera, deck(20).lerp(pose, t, arc: 0.5), card);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => true;
}

/// One card of the chosen pack, flat on the screen.
class CardFace extends StatelessWidget {
  const CardFace(this.card, {super.key, this.width = 52});

  final PlayingCard card;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width * CardArt.height,
    child: CustomPaint(painter: _FacePainter(card, CardArt.sheet)),
  );
}

class _FacePainter extends CustomPainter {
  const _FacePainter(this.card, this.sheet);

  final PlayingCard card;
  final Object? sheet;

  @override
  void paint(Canvas canvas, Size size) {
    final image = CardArt.sheet;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      CardArt.source(card),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.card != card || old.sheet != sheet;
}
