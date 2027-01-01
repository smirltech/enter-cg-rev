import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game/playing_card.dart';

/// The picture that holds all the cards, 13 columns by 5 rows.
abstract final class CardSheet {
  static const columns = 13;
  static const rows = 5;

  static ui.Image? image;

  static Future<void> load() async {
    final data = await rootBundle.load('assets/images/complete_card_deck1.png');
    image = await decodeImageFromList(data.buffer.asUint8List());
  }
}

/// A card, or its back when [card] is null.
class CardFace extends StatelessWidget {
  const CardFace(this.card, {super.key});

  final PlayingCard? card;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _CardPainter(
      column: card?.sheetColumn ?? 2,
      row: card?.sheetRow ?? 4,
    ),
    size: Size.infinite,
  );
}

class _CardPainter extends CustomPainter {
  const _CardPainter({required this.column, required this.row});

  final int column;
  final int row;

  @override
  void paint(Canvas canvas, Size size) {
    final sheet = CardSheet.image;
    if (sheet == null) return;
    final w = sheet.width / CardSheet.columns;
    final h = sheet.height / CardSheet.rows;
    final target = Offset.zero & size;
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(target, Radius.circular(size.width * 0.05)),
      )
      ..drawImageRect(
        sheet,
        Rect.fromLTWH(column * w, row * h, w, h),
        target,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CardPainter old) =>
      old.column != column || old.row != row;
}
