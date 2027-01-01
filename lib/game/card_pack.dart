import 'language.dart';

/// The drawings of the cards. Saved by index: add new ones at the end.
enum CardPack {
  /// Public domain deck (CC0), see `assets/images/CREDITS.md`.
  casino(),

  /// Big signs in four colours, with the effect of the special cards written.
  large(fourColours: true),

  /// The cards of the original game.
  original();

  const CardPack({this.fourColours = false});

  final bool fourColours;

  /// Only the cards with words on them change with the language.
  String sheetIn(Language language) =>
      this == large && language == Language.english
      ? 'assets/images/cards_large_en.webp'
      : 'assets/images/cards_$name.webp';
  String get preview => 'assets/images/preview_$name.webp';
}
