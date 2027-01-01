/// What is seen behind the table. Saved by index: add new ones at the end.
enum Backdrop {
  garden,
  savanna,
  beach,
  night,
  mountains,

  /// A picture chosen by the player, see `PhotoStore`.
  photo;

  String get asset => 'assets/images/scene_$name.webp';
}
