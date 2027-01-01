/// The table under the cards. Saved by index: add new ones at the end.
enum TableLook {
  green('Casino'),
  blue('Nuit bleue'),
  red('Royale'),
  purple('Art déco'),
  raffia('Raphia'),
  planks('Bois');

  const TableLook(this.label);

  final String label;
}
