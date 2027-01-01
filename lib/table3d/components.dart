import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart' hide Matrix4, Vector3;
import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:vector_math/vector_math_64.dart';

import '../game/playing_card.dart';
import 'camera.dart';
import 'card_art.dart';
import 'pose.dart';
import 'table_game.dart';

/// Draws on the plane of [model], with y pointing down as canvases expect.
void _onPlane(
  Canvas canvas,
  TableCamera camera,
  Matrix4 model,
  void Function() draw,
) {
  canvas
    ..save()
    ..transform(camera.planeTransform(model).storage)
    ..scale(1, -1);
  draw();
  canvas.restore();
}

/// The garden of the original game, now behind the table.
class GardenComponent extends Component with HasGameReference<TableGame> {
  @override
  void render(Canvas canvas) => drawGarden(canvas, game.camera3d.size);
}

void drawGarden(Canvas canvas, Size size) {
  final image = CardArt.garden;
  if (image == null) return;
  // The fence and flowers should stand around the far side of the table.
  final height = size.height * 0.62;
  final sourceWidth = image.height * size.width / height;
  canvas.drawImageRect(
    image,
    Rect.fromLTWH(
      (image.width - sourceWidth) * 0.5,
      0,
      sourceWidth,
      image.height.toDouble(),
    ),
    Rect.fromLTWH(0, 0, size.width, height),
    Paint()..filterQuality = FilterQuality.medium,
  );
}

/// The wooden table with its cloth.
class TableTopComponent extends Component with HasGameReference<TableGame> {
  static final _plane = Pose.flat(Vector3.zero(), faceUp: true).matrix;
  static final _below = Pose.flat(Vector3(0, -0.28, 0), faceUp: true).matrix;

  static RRect _shape(double inset) => RRect.fromLTRBR(
    -3.25 + inset,
    -4.7 + inset,
    3.25 - inset,
    5.2,
    Radius.circular(1.1 - inset),
  );

  static final _side = Paint()..color = const Color(0xFF3B1F0E);
  static final _wood = Paint()
    ..shader = Gradient.linear(
      const Offset(-3.25, -4.7),
      const Offset(3.25, 3),
      const [
        Color(0xFFA8642F),
        Color(0xFF7A431D),
        Color(0xFF9A5A2A),
        Color(0xFF6B3917),
      ],
      const [0, 0.35, 0.6, 1],
    );
  static final _groove = Paint()
    ..color = const Color(0xFF2A1408)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.05;
  static final _cloth = Paint()
    ..shader = Gradient.radial(
      const Offset(0, -0.6),
      5.2,
      const [Color(0xFF1F8A5B), Color(0xFF0E5A3A), Color(0xFF07331F)],
      const [0, 0.55, 1],
    );
  static final _line = Paint()
    ..color = const Color(0x55E9D8A6)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.03;

  @override
  void render(Canvas canvas) => draw(canvas, game.camera3d);

  static void draw(Canvas canvas, TableCamera camera) {
    _onPlane(canvas, camera, _below, () {
      canvas.drawRRect(_shape(0), _side);
    });
    _onPlane(canvas, camera, _plane, () {
      canvas
        ..drawRRect(_shape(0), _wood)
        ..drawRRect(_shape(0.28), _cloth)
        ..drawRRect(_shape(0.28), _groove)
        ..drawRRect(_shape(0.6), _line);
    });
  }
}

void drawTable(Canvas canvas, TableCamera camera) =>
    TableTopComponent.draw(canvas, camera);

/// A block of cards seen from its edge.
void drawBlock(
  Canvas canvas,
  TableCamera camera,
  int count,
  Pose Function(int index) poseOf,
) {
  if (count <= 0) return;
  drawShadow(canvas, camera, poseOf(0), strength: 0.55);
  for (var i = 0; i < count; i++) {
    _onPlane(canvas, camera, poseOf(i).matrix, () {
      canvas.drawRRect(CardArt.outline, i.isEven ? _edgeDark : _edgeLight);
    });
  }
}

final _edgeLight = Paint()..color = const Color(0xFFF4F1E8);
final _edgeDark = Paint()..color = const Color(0xFFB9B3A4);

/// The deck, with one back on top.
class DeckComponent extends Component with HasGameReference<TableGame> {
  @override
  void render(Canvas canvas) {
    final count = game.engine.deck.length;
    if (count == 0) return;
    final camera = game.camera3d;
    drawBlock(canvas, camera, count, TableGame.deckPose);
    drawCard(canvas, camera, TableGame.deckPose(count - 1), null);
  }
}

/// The lower part of the discard pile, under the cards that are still drawn
/// one by one.
class DiscardBlockComponent extends Component with HasGameReference<TableGame> {
  @override
  void render(Canvas canvas) => drawBlock(
    canvas,
    game.camera3d,
    game.engine.discard.length - TableGame.looseCards,
    (i) => TableGame.discardPose(i, roll: sin(i * 2.4) * 0.14),
  );
}

/// One card, moving by itself towards the place it is given.
class CardComponent extends Component with HasGameReference<TableGame> {
  CardComponent(this.card, this.pose) : _from = pose, _to = pose;

  final PlayingCard card;
  Pose pose;

  Pose _from;
  Pose _to;
  double _time = 0;
  double _duration = 0;
  double _delay = 0;
  double _arc = 0;

  bool get isMoving => _time < _duration || _delay > 0;

  /// Travels to [target]. Nothing changes if it is already on its way there.
  void moveTo(
    Pose target, {
    double duration = 0.3,
    double arc = 0,
    double delay = 0,
  }) {
    if ((target.position - _to.position).length < 1e-4 &&
        (target.normal - _to.normal).length < 1e-4 &&
        (isMoving || (pose.position - _to.position).length < 1e-4)) {
      return;
    }
    _from = pose;
    _to = target;
    _time = 0;
    _duration = duration;
    _delay = delay;
    _arc = arc;
  }

  /// Follows the finger, without waiting.
  void follow(Pose target, double dt) {
    pose = pose.lerp(target, min(1, dt * 22));
    _from = _to = pose;
    _time = _duration = _delay = 0;
  }

  @override
  void update(double dt) {
    if (!isMoving) return;
    if (_delay > 0) {
      _delay -= dt;
      return;
    }
    _time = min(_duration, _time + dt);
    final t = _time / _duration;
    final eased = t * t * (3 - 2 * t);
    pose = _from.lerp(_to, eased, arc: _arc);
  }

  /// The four corners on the screen.
  List<Offset> get corners {
    final m = pose.matrix;
    const x = CardArt.width / 2;
    const y = CardArt.height / 2;
    return [
      for (final (cx, cy) in const [(-x, -y), (x, -y), (x, y), (-x, y)])
        game.camera3d.project(m.transform3(Vector3(cx, cy, 0))),
    ];
  }

  bool containsScreenPoint(Offset p) =>
      (Path()..addPolygon(corners, true)).contains(p);

  Rect get screenBounds {
    final c = corners;
    return Rect.fromLTRB(
      c.map((p) => p.dx).reduce(min),
      c.map((p) => p.dy).reduce(min),
      c.map((p) => p.dx).reduce(max),
      c.map((p) => p.dy).reduce(max),
    );
  }

  @override
  void render(Canvas canvas) {
    // Waiting to be dealt: still inside the deck.
    if (_delay > 0 && _time == 0) return;
    final camera = game.camera3d;
    // Cards at rest on the pile share the shadow of the whole pile.
    final onPile = !isMoving && game.isOnPile(card);
    if (pose.position.z < 2.4 && !onPile) drawShadow(canvas, camera, pose);
    drawCard(canvas, camera, pose, card);
    final order = game.engine.selection.indexOf(card);
    if (order >= 0) _drawOrder(canvas, camera, order + 1);
  }

  /// The place of a selected card in the order of play, on a gold coin.
  void _drawOrder(Canvas canvas, TableCamera camera, int order) {
    final text = TextPainter(
      text: TextSpan(
        text: '$order',
        style: const TextStyle(
          fontFamily: 'LilitaOne',
          fontSize: 20,
          color: Color(0xFF3B1F0E),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    _onPlane(canvas, camera, pose.matrix, () {
      canvas
        ..translate(-0.33, -CardArt.height / 2 - 0.13)
        ..drawCircle(Offset.zero, 0.16, Paint()..color = _coinEdge)
        ..drawCircle(Offset.zero, 0.135, Paint()..color = _coin)
        ..scale(0.2 / 20);
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    });
    text.dispose();
  }

  static const _coinEdge = Color(0xFF7A4A12);
  static const _coin = Color(0xFFFFC93C);
}

/// The suit asked for, floating above the discard pile.
class RequestedSuitComponent extends Component
    with HasGameReference<TableGame> {
  double _time = 0;

  @override
  void update(double dt) => _time += dt;

  @override
  void render(Canvas canvas) {
    final suit = game.engine.requestedSuit;
    if (suit == null) return;
    final camera = game.camera3d;
    final position = TableGame.discardPose(0).position
      ..y = 1.15 + sin(_time * 2.5) * 0.08
      ..z -= 0.55;
    // A coin that swings from side to side, always readable.
    final swing = sin(_time * 1.8) * 0.5;
    final pose = Pose.looking(
      position,
      normal: camera.forward * -cos(swing) + TableCamera.right * sin(swing),
      up: camera.up,
    );
    drawShadow(canvas, camera, pose, strength: 0.25);
    _onPlane(canvas, camera, pose.matrix, () {
      canvas
        ..drawCircle(
          Offset.zero,
          0.42,
          Paint()..color = const Color(0xFFD9A441),
        )
        ..drawCircle(
          Offset.zero,
          0.36,
          Paint()..color = const Color(0xFFFFFDF5),
        )
        ..save()
        ..scale(0.5);
      canvas
        ..drawPath(suitPath(suit), Paint()..color = suitColor(suit))
        ..restore();
    });
  }
}

/// A suit drawn in a square of side 1 around the origin, y down.
Path suitPath(int suit) {
  final p = Path();
  switch (suit) {
    case Suit.heart:
      p
        ..moveTo(0, 0.5)
        ..cubicTo(-0.2, 0.25, -0.5, 0.08, -0.5, -0.2)
        ..cubicTo(-0.5, -0.5, -0.1, -0.55, 0, -0.24)
        ..cubicTo(0.1, -0.55, 0.5, -0.5, 0.5, -0.2)
        ..cubicTo(0.5, 0.08, 0.2, 0.25, 0, 0.5);
    case Suit.diamond:
      p
        ..moveTo(0, -0.5)
        ..quadraticBezierTo(0.14, -0.2, 0.38, 0)
        ..quadraticBezierTo(0.14, 0.2, 0, 0.5)
        ..quadraticBezierTo(-0.14, 0.2, -0.38, 0)
        ..quadraticBezierTo(-0.14, -0.2, 0, -0.5);
    case Suit.club:
      p
        ..addOval(Rect.fromCircle(center: const Offset(0, -0.26), radius: 0.23))
        ..addOval(
          Rect.fromCircle(center: const Offset(-0.25, 0.1), radius: 0.23),
        )
        ..addOval(
          Rect.fromCircle(center: const Offset(0.25, 0.1), radius: 0.23),
        )
        ..addOval(Rect.fromCircle(center: Offset.zero, radius: 0.14))
        ..addPath(_stem, Offset.zero);
    default:
      p
        ..moveTo(0, -0.5)
        ..cubicTo(0.2, -0.25, 0.5, -0.08, 0.5, 0.15)
        ..cubicTo(0.5, 0.42, 0.12, 0.42, 0, 0.18)
        ..cubicTo(-0.12, 0.42, -0.5, 0.42, -0.5, 0.15)
        ..cubicTo(-0.5, -0.08, -0.2, -0.25, 0, -0.5)
        ..addPath(_stem, Offset.zero);
  }
  return p..close();
}

final _stem = Path()
  ..moveTo(0.03, 0.05)
  ..quadraticBezierTo(0.04, 0.4, 0.2, 0.5)
  ..lineTo(-0.2, 0.5)
  ..quadraticBezierTo(-0.04, 0.4, -0.03, 0.05)
  ..close();

/// The colour of [suit] in the chosen card pack.
Color suitColor(int suit) => switch (suit) {
  Suit.diamond when CardArt.pack.fourColours => const Color(0xFF1259C3),
  Suit.club when CardArt.pack.fourColours => const Color(0xFF157A3C),
  Suit.heart || Suit.diamond => const Color(0xFFE21B12),
  _ => const Color(0xFF111111),
};

/// The shadow falls on the cloth, softer and further as the card rises.
void drawShadow(
  Canvas canvas,
  TableCamera camera,
  Pose pose, {
  double strength = 0.45,
}) {
  final image = CardArt.shadow;
  if (image == null) return;
  final height = max(0.0, pose.position.y);
  final m = pose.rotation.asRotationMatrix();
  final along = m.getColumn(0);
  final top = m.getColumn(1);
  // A standing card casts a thin shadow.
  final depth = max(0.25, sqrt(top.x * top.x + top.z * top.z));
  final ground = Pose.flat(
    Vector3(
      pose.position.x + height * 0.18,
      0.002,
      pose.position.z + height * 0.1,
    ),
    faceUp: true,
    roll: atan2(-along.z, along.x.abs() < 1e-6 ? 1e-6 : along.x),
  );
  final spread = 1 + height * 0.12;
  _onPlane(canvas, camera, ground.matrix, () {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromCenter(
        center: Offset.zero,
        width: 1.6 * spread,
        height: 2.05 * spread * depth,
      ),
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, strength / (1 + height * 0.6))
        ..filterQuality = FilterQuality.low,
    );
  });
}

/// Draws the visible side of a card, a little darker when it turns away from
/// the light.
void drawCard(Canvas canvas, TableCamera camera, Pose pose, PlayingCard? card) {
  final sheet = CardArt.sheet;
  if (sheet == null) return;
  final normal = pose.normal;
  final facing = normal.dot((TableCamera.eye - pose.position)..normalize());
  if (facing.abs() < 0.01) return; // seen exactly from its edge
  final seen = facing > 0 ? normal : -normal;
  final light = seen.dot(_light).clamp(0.0, 1.0);
  final shade = (200 + 55 * light).round();
  _onPlane(canvas, camera, pose.matrix, () {
    canvas.drawImageRect(
      sheet,
      CardArt.source(facing > 0 ? card : null),
      CardArt.rect,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..isAntiAlias = true
        ..colorFilter = ColorFilter.mode(
          Color.fromARGB(255, shade, shade, shade),
          BlendMode.modulate,
        ),
    );
  });
}

final _light = Vector3(-0.15, 0.8, 0.58)..normalize();
