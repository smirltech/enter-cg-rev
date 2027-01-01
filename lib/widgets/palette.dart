import 'package:material_ui/material_ui.dart';

/// Colours taken from the table itself: cloth, wood, gold and cards.
abstract final class Palette {
  static const cloth = Color(0xFF14704A);
  static const clothDark = Color(0xFF07331F);
  static const well = Color(0xFF0A4A30);
  static const wellEdge = Color(0xFF052A19);
  static const wood = Color(0xFF9A5A2A);
  static const woodMid = Color(0xFF7A431D);
  static const woodDark = Color(0xFF3B1F0E);
  static const gold = Color(0xFFFFC93C);
  static const goldDark = Color(0xFFB87410);
  static const card = Color(0xFFFFF8E7);
  static const cardDim = Color(0xFFC9DCCB);
  static const red = Color(0xFFD8232A);
  static const redDark = Color(0xFF8A1016);
  static const ink = Color(0xFF2A1408);
}

/// The two typefaces: one to play, one to read.
abstract final class Fonts {
  static TextStyle display(double size, {Color color = Palette.card}) =>
      TextStyle(
        fontFamily: 'LilitaOne',
        fontSize: size,
        height: 1.1,
        color: color,
        fontWeight: FontWeight.normal,
      );

  static TextStyle body(
    double size, {
    Color color = Palette.card,
    bool strong = false,
  }) => TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    height: 1.3,
    color: color,
    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
  );
}
