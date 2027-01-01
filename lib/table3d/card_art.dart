import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show decodeImageFromList;

import '../game/backdrop.dart';
import '../game/card_pack.dart';
import '../game/playing_card.dart';
import '../l10n/texts.dart';

/// The pictures drawn in the 3D scene.
abstract final class CardArt {
  static const _columns = 13;
  static const _rows = 5;
  static const _gutter = 4.0;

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

  static CardPack pack = CardPack.casino;
  static Image? sheet;
  static Image? backdrop;
  static int _backdropRequest = 0;
  static Image? shadow;

  static Future<void> load(CardPack pack) async {
    shadow = await _softShadow();
    await use(pack);
  }

  /// Changes the drawings of the cards. The old ones stay until the new ones
  /// are ready.
  static Future<void> use(CardPack chosen) async {
    pack = chosen;
    final asset = chosen.sheetIn(language.value);
    final loaded = await _asset(asset);
    // Another pack or language may have been chosen in the meantime.
    if (pack != chosen || chosen.sheetIn(language.value) != asset) {
      return loaded.dispose();
    }
    sheet?.dispose();
    sheet = loaded;
  }

  /// Changes what is seen behind the table. Returns false, and keeps the old
  /// picture, when [photo] is missing or cannot be read.
  static Future<bool> useBackdrop(Backdrop chosen, {Uint8List? photo}) async {
    final request = ++_backdropRequest;
    final Image loaded;
    if (chosen == Backdrop.photo) {
      if (photo == null) return false;
      try {
        loaded = await decodeImageFromList(photo);
      } catch (e) {
        debugPrint('Photo could not be shown: $e');
        return false;
      }
    } else {
      loaded = await _asset(chosen.asset);
    }
    if (request != _backdropRequest) {
      loaded.dispose();
      return true;
    }
    backdrop?.dispose();
    backdrop = loaded;
    return true;
  }

  static Future<Image> _asset(String path) async {
    final data = await rootBundle.load(path);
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
