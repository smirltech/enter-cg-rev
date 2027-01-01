/// What is seen behind the table. Saved by index: add new ones at the end.
enum Backdrop {
  garden('Jardin'),
  savanna('Savane'),
  beach('Plage'),
  night('Ville la nuit'),
  mountains('Montagnes'),

  /// A picture chosen by the player, see `PhotoStore`.
  photo('Ma photo');

  const Backdrop(this.label);

  final String label;

  String get asset => 'assets/images/scene_$name.webp';
}
