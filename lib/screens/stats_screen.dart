import 'package:material_ui/material_ui.dart';

import '../game/table_state.dart';
import '../l10n/texts.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.table});

  final TableState table;

  @override
  Widget build(BuildContext context) {
    final results = table.results.reversed.toList();
    return ClothScreen(
      title: tr.scores,
      child:
          results.isEmpty &&
              table.rankingPoints == 0 &&
              table.wins + table.losses == 0
          ? _empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _ranking(),
                const SizedBox(height: 14),
                _summary(),
                const SizedBox(height: 24),
                if (results.isNotEmpty) ...[
                  Text(tr.finishedGames, style: Fonts.display(22)),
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
        Text(tr.noGame, textAlign: TextAlign.center, style: Fonts.display(24)),
        Text(
          tr.noGameText(table.maxScore),
          textAlign: TextAlign.center,
          style: Fonts.body(16, color: Palette.cardDim),
        ),
      ],
    ),
  );

  Widget _ranking() => Well(
    child: Row(
      spacing: 12,
      children: [
        const Icon(Icons.leaderboard_rounded, size: 40, color: Palette.gold),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr.ranking, style: Fonts.display(18)),
              Text(
                tr.rankingText(table.level.rankingFactor),
                style: Fonts.body(14, color: Palette.cardDim),
              ),
            ],
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${table.rankingPoints}',
              style: Fonts.display(34, color: Palette.gold),
            ),
          ),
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
              Expanded(child: _Number('${table.wins}', tr.won)),
              Expanded(
                child: _Number(
                  tr.percent(table.winPercent),
                  tr.success,
                  color: Palette.gold,
                  size: 46,
                ),
              ),
              Expanded(child: _Number('${table.losses}', tr.lost)),
            ],
          ),
          const SizedBox(height: 12),
          ScoreBar(value: table.winPercent / 100, height: 14),
          if (best != null && worst != null) ...[
            const SizedBox(height: 14),
            _line(tr.bestResult, best),
            _line(tr.worstResult, worst),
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
        Text(tr.result(r.user, r.comp), style: Fonts.display(18)),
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
                  won ? tr.gameWon : tr.gameLost,
                  style: Fonts.body(16, strong: true),
                ),
                Text(
                  tr.gameLine(result),
                  style: Fonts.body(14, color: Palette.cardDim),
                ),
              ],
            ),
          ),
          Text(tr.result(result.user, result.comp), style: Fonts.display(22)),
        ],
      ),
    );
  }
}
