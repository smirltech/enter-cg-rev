import 'package:material_ui/material_ui.dart';

import '../game/table_state.dart';
import '../widgets/palette.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.table});

  final TableState table;

  @override
  Widget build(BuildContext context) {
    final best = table.bestResult;
    final worst = table.worstResult;
    String score(GameResult? r) => r == null ? '-' : '${r.user}/${r.comp}';

    return Scaffold(
      backgroundColor: Palette.dropDown,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 4, bottom: 10),
              child: Text(
                'STATISTIQUE',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            const ColoredBox(
              color: Palette.statsBand,
              child: _Row(['No.', 'VOUS', 'ORDI', 'ÉCART', '%']),
            ),
            Expanded(
              child: table.results.isEmpty
                  ? const Center(child: Text('Aucune partie terminée.'))
                  : ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: table.results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final r = table.results[i];
                        final percent = r.percent;
                        return _Row([
                          '${r.id}',
                          '${r.user}',
                          '${r.comp}',
                          '${r.diff}',
                          percent == null ? '-' : '$percent%',
                        ]);
                      },
                    ),
            ),
            Container(
              color: Palette.statsBand,
              padding: const EdgeInsets.all(4),
              child: Row(
                children: [
                  Expanded(child: Text('Meilleur score : ${score(best)}')),
                  Text('Pire score : ${score(worst)}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.cells);

  final List<String> cells;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, text) in cells.indexed)
        Expanded(
          flex: i == 0 ? 3 : 5,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Text(
              text,
              textAlign: i == 0 ? TextAlign.left : TextAlign.right,
            ),
          ),
        ),
    ],
  );
}
