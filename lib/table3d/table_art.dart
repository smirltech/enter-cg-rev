import 'dart:math';
import 'dart:ui';

import '../game/table_look.dart';

typedef _Style = ({
  List<Color> cloth,
  List<Color> frame,
  Color side,
  Color line,
  void Function(Canvas canvas)? motif,
});

/// Draws the top of the table, seen from above: the frame, the cloth and its
/// motif.
///
/// It is painted once on a picture, so that a rich motif costs nothing while
/// playing.
abstract final class TableArt {
  /// The table in world units, the far side first.
  static const bounds = Rect.fromLTRB(-3.25, -4.7, 3.25, 5.2);
  static const _pixels = 200.0;

  static TableLook look = TableLook.green;
  static Image? _image;
  static TableLook? _painted;

  static RRect shape(double inset) => RRect.fromLTRBR(
    bounds.left + inset,
    bounds.top + inset,
    bounds.right - inset,
    bounds.bottom,
    Radius.circular(1.1 - inset),
  );

  static Color get side => _styles[look]!.side;

  static Image get image {
    if (_painted != look) {
      _image?.dispose();
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)
        ..scale(_pixels)
        ..translate(-bounds.left, -bounds.top);
      paint(canvas, look);
      final picture = recorder.endRecording();
      _image = picture.toImageSync(
        (bounds.width * _pixels).round(),
        (bounds.height * _pixels).round(),
      );
      picture.dispose();
      _painted = look;
    }
    return _image!;
  }

  static void paint(Canvas canvas, TableLook look) {
    final style = _styles[look]!;
    final cloth = shape(0.28);
    canvas
      ..drawRRect(
        shape(0),
        Paint()
          ..shader = Gradient.linear(
            bounds.topLeft,
            const Offset(3.25, 3),
            style.frame,
            const [0, 0.35, 0.6, 1],
          ),
      )
      ..drawRRect(shape(0.05), _stroke(const Color(0x33FFFFFF), 0.025))
      ..save()
      ..clipRRect(cloth)
      ..drawRRect(
        cloth,
        Paint()
          ..shader = Gradient.radial(
            const Offset(0, -0.6),
            5.2,
            style.cloth,
            const [0, 0.55, 1],
          ),
      );
    style.motif?.call(canvas);
    // The frame throws a soft shadow on the cloth.
    canvas
      ..drawRRect(
        cloth,
        _stroke(const Color(0x66000000), 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.09),
      )
      ..restore()
      ..drawRRect(cloth, _stroke(style.side, 0.05))
      ..drawRRect(shape(0.6), _stroke(style.line, 0.03));
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  static const _wood = [
    Color(0xFFA8642F),
    Color(0xFF7A431D),
    Color(0xFF9A5A2A),
    Color(0xFF6B3917),
  ];
  static const _walnut = [
    Color(0xFF6E4A33),
    Color(0xFF45291A),
    Color(0xFF5E3C28),
    Color(0xFF3A2115),
  ];
  static const _mahogany = [
    Color(0xFF8E3A20),
    Color(0xFF5C1E10),
    Color(0xFF7B2F1A),
    Color(0xFF4A170C),
  ];
  static const _lacquer = [
    Color(0xFF4A4450),
    Color(0xFF1C1820),
    Color(0xFF3A3440),
    Color(0xFF141118),
  ];
  static const _steel = [
    Color(0xFF59636B),
    Color(0xFF323A40),
    Color(0xFF4C565D),
    Color(0xFF272D32),
  ];

  static final Map<TableLook, _Style> _styles = {
    TableLook.green: (
      cloth: const [Color(0xFF1F8A5B), Color(0xFF0E5A3A), Color(0xFF07331F)],
      frame: _wood,
      side: const Color(0xFF3B1F0E),
      line: const Color(0x55E9D8A6),
      motif: null,
    ),
    TableLook.blue: (
      cloth: const [Color(0xFF2F6FB5), Color(0xFF17437F), Color(0xFF0A2147)],
      frame: _walnut,
      side: const Color(0xFF22130B),
      line: const Color(0x88D5E4F5),
      motif: _diamonds,
    ),
    TableLook.red: (
      cloth: const [Color(0xFFB52B36), Color(0xFF7D1320), Color(0xFF430710)],
      frame: _mahogany,
      side: const Color(0xFF2A0C06),
      line: const Color(0xB3FFC93C),
      motif: _suits,
    ),
    TableLook.purple: (
      cloth: const [Color(0xFF7246A0), Color(0xFF47256E), Color(0xFF220F3A)],
      frame: _lacquer,
      side: const Color(0xFF0B090D),
      line: const Color(0xB3E9C46A),
      motif: _fans,
    ),
    TableLook.raffia: (
      cloth: const [Color(0xFFC79A5B), Color(0xFF9C6E37), Color(0xFF65431D)],
      frame: _lacquer,
      side: const Color(0xFF120C08),
      line: const Color(0xCC2A1408),
      motif: _raffia,
    ),
    TableLook.planks: (
      cloth: const [Color(0xFF9C6B42), Color(0xFF744A2A), Color(0xFF452814)],
      frame: _steel,
      side: const Color(0xFF15191C),
      line: const Color(0x00000000),
      motif: _planks,
    ),
  };

  /// A quilt of thin crossed lines.
  static void _diamonds(Canvas canvas) {
    const step = 0.72;
    final path = Path();
    for (var x = -12 * step; x < 12 * step; x += step) {
      path
        ..moveTo(x, bounds.top)
        ..relativeLineTo(bounds.height * 0.6, bounds.height)
        ..moveTo(x, bounds.top)
        ..relativeLineTo(-bounds.height * 0.6, bounds.height);
    }
    canvas
      ..drawPath(
        path.shift(const Offset(0, 0.02)),
        _stroke(const Color(0x33000000), 0.03),
      )
      ..drawPath(path, _stroke(const Color(0x269CC8F5), 0.02));
  }

  /// Small suits woven tone on tone.
  static void _suits(Canvas canvas) {
    final paint = Paint()..color = const Color(0x29FFB98A);
    const step = 0.78;
    for (var row = 0; row < 14; row++) {
      for (var col = -5; col <= 5; col++) {
        final at = Offset(
          (col + (row.isOdd ? 0.5 : 0)) * step,
          bounds.top + 0.4 + row * step * 0.9,
        );
        canvas.drawPath(_suit((col + row * 2) % 4).shift(at), paint);
      }
    }
  }

  static Path _suit(int suit) {
    const r = 0.075;
    final stem = Path()
      ..moveTo(0, 0.02)
      ..lineTo(0.07, 0.19)
      ..lineTo(-0.07, 0.19)
      ..close();
    Path circle(double x, double y) =>
        Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
    Path join(List<Path> parts) =>
        parts.reduce((a, b) => Path.combine(PathOperation.union, a, b));
    switch (suit) {
      case 0:
        return Path()
          ..moveTo(0, -0.18)
          ..lineTo(0.13, 0)
          ..lineTo(0, 0.18)
          ..lineTo(-0.13, 0)
          ..close();
      case 1:
        return join([
          circle(0, -0.1),
          circle(-0.085, 0.03),
          circle(0.085, 0.03),
          stem,
        ]);
      case 2:
        return Path()
          ..moveTo(0, 0.17)
          ..cubicTo(-0.32, -0.06, -0.13, -0.26, 0, -0.09)
          ..cubicTo(0.13, -0.26, 0.32, -0.06, 0, 0.17)
          ..close();
      default:
        return join([
          Path()
            ..moveTo(0, -0.18)
            ..cubicTo(-0.32, 0.05, -0.13, 0.2, 0, 0.07)
            ..cubicTo(0.13, 0.2, 0.32, 0.05, 0, -0.18)
            ..close(),
          stem,
        ]);
    }
  }

  /// Golden fans laid like scales.
  static void _fans(Canvas canvas) {
    const r = 0.62;
    for (var row = 0; row < 36; row++) {
      for (var col = -6; col <= 6; col++) {
        final centre = Offset(
          (col * 2 + (row.isOdd ? 1 : 0)) * r,
          bounds.top + row * r / 2,
        );
        // Each fan covers the lower half of the ones behind it.
        canvas.drawCircle(centre, r, Paint()..color = const Color(0xFF3E2062));
        for (final part in const [0.97, 0.74, 0.51, 0.28]) {
          canvas.drawCircle(
            centre,
            r * part,
            _stroke(const Color(0x4DE9C46A), part > 0.9 ? 0.03 : 0.018),
          );
        }
      }
    }
    // The light of the lamp, lost under the fans.
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = Gradient.radial(
          const Offset(0, -0.6),
          5.2,
          const [Color(0x40B98AE8), Color(0x00000000), Color(0x80120620)],
          const [0, 0.55, 1],
        ),
    );
  }

  /// Nested lozenges and hatching, after the raffia cloths of the Kuba.
  static void _raffia(Canvas canvas) {
    const w = 1.3;
    const h = 1.3;
    final dark = Path();
    final light = Path();
    void lozenge(Path path, Offset c, double k) => path
      ..moveTo(c.dx, c.dy - h / 2 * k)
      ..lineTo(c.dx + w / 2 * k, c.dy)
      ..lineTo(c.dx, c.dy + h / 2 * k)
      ..lineTo(c.dx - w / 2 * k, c.dy)
      ..close();
    for (var row = 0; row < 18; row++) {
      for (var col = -4; col <= 4; col++) {
        final c = Offset(
          (col + (row.isOdd ? 0.5 : 0)) * w,
          bounds.top + row * h / 2,
        );
        if (row.isEven) {
          for (final k in const [0.92, 0.66, 0.4]) {
            lozenge(dark, c, k);
          }
          lozenge(light, c, 0.79);
          lozenge(light, c, 0.14);
        } else {
          // Hatching that follows the edges of the lozenge.
          for (var i = -3; i <= 3; i++) {
            final s = i / 8;
            dark
              ..moveTo(c.dx + (s - 0.22) * w, c.dy + (s + 0.22) * h)
              ..lineTo(c.dx + (s + 0.22) * w, c.dy + (s - 0.22) * h);
          }
          lozenge(light, c, 0.9);
        }
      }
    }
    canvas
      ..drawPath(light, _stroke(const Color(0x59FFE9BF), 0.03))
      ..drawPath(dark, _stroke(const Color(0x8C2A1408), 0.045));
  }

  /// Bare boards with their grain.
  static void _planks(Canvas canvas) {
    final random = Random(5);
    const width = 0.93;
    for (var i = 0; i < 7; i++) {
      final left = bounds.left + i * width;
      final board = Rect.fromLTWH(left, bounds.top, width, bounds.height);
      canvas
        ..save()
        ..clipRect(board)
        ..drawRect(
          board,
          Paint()
            ..color =
                (i.isEven ? const Color(0xFF000000) : const Color(0xFFFFD9A0))
                    .withValues(alpha: 0.04 + random.nextDouble() * 0.09),
        );
      for (var g = 0; g < 9; g++) {
        final x = left + random.nextDouble() * width;
        final path = Path()..moveTo(x, bounds.top);
        var at = x;
        for (var y = bounds.top; y < bounds.bottom; y += 1.1) {
          final next = x + (random.nextDouble() - 0.5) * 0.14;
          path.cubicTo(at, y + 0.4, next, y + 0.7, next, y + 1.1);
          at = next;
        }
        canvas.drawPath(
          path,
          _stroke(
            const Color(0xFF2A1408)
                .withValues(alpha: 0.1 + random.nextDouble() * 0.16),
            0.012 + random.nextDouble() * 0.02,
          ),
        );
      }
      canvas.restore();
      // The joint, and the end of a board here and there.
      final end = bounds.top + 1.5 + random.nextDouble() * 6;
      canvas
        ..drawLine(
          board.topLeft,
          board.bottomLeft,
          _stroke(const Color(0xB31E1008), 0.03),
        )
        ..drawLine(
          Offset(left, end),
          Offset(left + width, end),
          _stroke(const Color(0xB31E1008), 0.025),
        );
    }
  }
}
