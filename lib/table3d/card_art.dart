import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show decodeImageFromList;

import '../game/playing_card.dart';

/// The pictures drawn in the 3D scene.
abstract final class CardArt {
  static const _columns = 13;
  static const _rows = 5;
  static const _gutter = 3.0;

  /// Size of a card in world units.
  static const width = 1.0;
  static const height = 1.45;
  static const radius = 0.055;
  static final rect = Rect.fromCenter(
    center: Offset.zero,
    width: width,
    height: height,
  );
  static final outline = RRect.fromRectAndRadius(
    rect,
    const Radius.circular(radius),
  );

  static Image? sheet;
  static Image? garden;
  static Image? shadow;

  static Future<void> load() async {
    sheet = await _asset('cards');
    garden = await _asset('flower_menubackground');
    shadow = await _softShadow();
  }

  static Future<Image> _asset(String name) async {
    final data = await rootBundle.load('assets/images/$name.png');
    return decodeImageFromList(data.buffer.asUint8List());
  }

  /// The blur is drawn once, then reused under every card.
  static Future<Image> _softShadow() {
    final recorder = PictureRecorder();
    Canvas(recorder).drawRRect(
      RRect.fromLTRBR(24, 24, 104, 140, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFF000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    return recorder.endRecording().toImage(128, 164);
  }

  /// Where [card] is on the sheet; null gives the back.
  static Rect source(PlayingCard? card) {
    final w = sheet!.width / _columns;
    final h = sheet!.height / _rows;
    return Rect.fromLTWH(
      (card?.sheetColumn ?? 2) * w,
      (card?.sheetRow ?? 4) * h,
      w,
      h,
    ).deflate(_gutter);
  }
}
