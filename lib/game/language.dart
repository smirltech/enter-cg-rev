/// The languages of the game, each written in its own words. Saved by index:
/// add new ones at the end.
enum Language {
  french('fr', 'Français'),
  english('en', 'English');

  const Language(this.code, this.label);

  final String code;
  final String label;
}
