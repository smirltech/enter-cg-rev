/// The drawings of the cards. Saved by index: add new ones at the end.
enum CardPack {
  /// Public domain deck (CC0), see `assets/images/CREDITS.md`.
  casino('Casino'),

  /// Big signs in four colours, with the effect of the special cards written.
  large('Grands signes', fourColours: true),

  /// The cards of the original game.
  original('Original');

  const CardPack(this.label, {this.fourColours = false});

  final String label;
  final bool fourColours;

  String get sheet => 'assets/images/cards_$name.webp';
  String get preview => 'assets/images/preview_$name.webp';
}
