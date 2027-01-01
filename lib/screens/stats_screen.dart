import 'package:material_ui/material_ui.dart';

import '../game/table_state.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.table});

  final TableState table;

  @override
  Widget build(BuildContext context) {
    final results = table.results.reversed.toList();
    return ClothScreen(
      title: 'Scores',
      child: results.isEmpty && table.wins + table.losses == 0
          ? _empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _summary(),
                const SizedBox(height: 24),
                if (results.isNotEmpty) ...[
                  Text('Parties terminées', style: Fonts.display(22)),
                  const SizedBox(height: 10),
                  Well(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(
                      children: [
                        for (final (i, r) in results.indexed) ...[
                          if (i > 0)
                            const Divider(height: 1, color: Palette.cloth),
                          _Game(r),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _empty() => Padding(
    padding: const EdgeInsets.all(32),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 10,
      children: [
        const Icon(Icons.emoji_events_rounded, size: 84, color: Palette.gold),
        Text(
          'Aucune partie terminée',
          textAlign: TextAlign.center,
          style: Fonts.display(24),
        ),
        Text(
          'Jouez jusqu’à ce qu’un joueur atteigne ${table.maxScore} points. '
          'Le résultat apparaîtra ici.',
          textAlign: TextAlign.center,
          style: Fonts.body(16, color: Palette.cardDim),
        ),
      ],
    ),
  );

  Widget _summary() {
    final best = table.bestResult;
    final worst = table.worstResult;
    return Well(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _Number('${table.wins}', 'Gagnées')),
              Expanded(
                child: _Number(
                  '${table.winPercent} %',
                  'Réussite',
                  color: Palette.gold,
                  size: 46,
                ),
              ),
              Expanded(child: _Number('${table.losses}', 'Perdues')),
            ],
          ),
          const SizedBox(height: 12),
          ScoreBar(value: table.winPercent / 100, height: 14),
          if (best != null && worst != null) ...[
            const SizedBox(height: 14),
            _line('Meilleur résultat', best),
            _line('Moins bon résultat', worst),
          ],
        ],
      ),
    );
  }

  Widget _line(String label, GameResult r) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: Fonts.body(16, color: Palette.cardDim)),
        ),
        Text('${r.user} à ${r.comp}', style: Fonts.display(18)),
      ],
    ),
  );
}

class _Number extends StatelessWidget {
  const _Number(
    this.value,
    this.label, {
    this.color = Palette.card,
    this.size = 32,
  });

  final String value;
  final String label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 52,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: Fonts.display(size, color: color)),
        ),
      ),
      Text(label, style: Fonts.body(15, color: Palette.cardDim)),
    ],
  );
}

class _Game extends StatelessWidget {
  const _Game(this.result);

  final GameResult result;

  @override
  Widget build(BuildContext context) {
    final won = result.diff > 0;
    final percent = result.percent;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Icon(
            won ? Icons.emoji_events_rounded : Icons.close_rounded,
            color: won ? Palette.gold : Palette.cardDim,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  won ? 'Gagnée' : 'Perdue',
                  style: Fonts.body(16, strong: true),
                ),
                Text(
                  'Partie ${result.id}, écart ${result.diff}'
                  '${percent == null ? '' : ' ($percent %)'}',
                  style: Fonts.body(14, color: Palette.cardDim),
                ),
              ],
            ),
          ),
          Text('${result.user} à ${result.comp}', style: Fonts.display(22)),
        ],
      ),
    );
  }
}
