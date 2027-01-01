import 'package:material_ui/material_ui.dart';

import '../game/ai.dart';
import '../game/card_pack.dart';
import '../game/table_state.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../table3d/card_art.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';
import '../widgets/toast.dart';

class OptionsScreen extends StatefulWidget {
  const OptionsScreen({super.key, required this.session});

  final Session session;

  @override
  State<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends State<OptionsScreen> {
  Session get session => widget.session;
  TableState get table => session.table;

  @override
  void initState() {
    super.initState();
    session.audio.playMusic(Music.options);
  }

  void _set(VoidCallback change) {
    setState(change);
    session.save();
  }

  Future<void> _reset() async {
    final sure = await showGeneralDialog<bool>(
      context: context,
      pageBuilder: (context, _, _) => GameDialog(
        title: 'Tout effacer ?',
        children: [
          Text(
            'Vos scores et vos parties terminées seront effacés. Le niveau et '
            'le score à atteindre reprendront leur valeur de départ.',
            textAlign: TextAlign.center,
            style: Fonts.body(16),
          ),
          const SizedBox(height: 18),
          GameButton(
            look: ButtonLook.red,
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Effacer'),
          ),
          const SizedBox(height: 10),
          GameButton(
            look: ButtonLook.wood,
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    _set(table.reset);
    showToast(context, 'Scores effacés');
  }

  @override
  Widget build(BuildContext context) => ClothScreen(
    title: 'Options',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        _section('Niveau', _level()),
        _section(
          'Score à atteindre',
          _Stepper(
            name: 'maxScore',
            index: TableState.maxScoreChoices.indexOf(table.maxScore),
            count: TableState.maxScoreChoices.length,
            onChanged: (i) =>
                _set(() => table.maxScore = TableState.maxScoreChoices[i]),
            child: Text('${table.maxScore} points', style: Fonts.display(24)),
          ),
        ),
        _section(
          'Jeu de cartes',
          Row(
            spacing: 8,
            children: [
              for (final pack in CardPack.values)
                Expanded(child: _packChoice(pack)),
            ],
          ),
          well: false,
        ),
        _section(
          'Son',
          Column(
            children: [
              _volume(Icons.music_note_rounded, 'Musique', table.musicVolume, (
                v,
              ) {
                setState(() => table.musicVolume = v);
                session.audio.setMusicVolume(v);
              }),
              _volume(Icons.volume_up_rounded, 'Effets', table.clickVolume, (
                v,
              ) {
                setState(() => table.clickVolume = v);
                session.audio.setClickVolume(v);
              }, onEnd: () => session.audio.click(Click.play)),
            ],
          ),
        ),
        GameButton(
          look: ButtonLook.red,
          onPressed: _reset,
          child: const Text('Effacer les scores'),
        ),
      ],
    ),
  );

  Widget _section(String title, Widget child, {bool well = true}) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(title, style: Fonts.display(22)),
        if (well) Well(child: child) else child,
      ],
    ),
  );

  Widget _level() => Column(
    children: [
      _Stepper(
        name: 'level',
        index: table.level.index,
        count: AiLevel.values.length,
        onChanged: (i) => _set(() => table.level = AiLevel.values[i]),
        child: Text(
          table.level.label,
          style: Fonts.display(28, color: Palette.gold),
        ),
      ),
      const SizedBox(height: 12),
      // Steps that rise with the difficulty.
      SizedBox(
        height: 44,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final level in AiLevel.values)
              Expanded(
                child: Semantics(
                  button: true,
                  label: level.label,
                  selected: level == table.level,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      uiClick?.call();
                      _set(() => table.level = level);
                    },
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 12 + level.index * 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: level.index <= table.level.index
                              ? Palette.gold
                              : Palette.cloth,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        '${table.level.description}\n'
        '${table.level.startingHand} cartes au départ.',
        textAlign: TextAlign.center,
        style: Fonts.body(16),
      ),
    ],
  );

  Widget _packChoice(CardPack pack) {
    final chosen = table.cardPack == pack;
    return Semantics(
      button: true,
      selected: chosen,
      child: GestureDetector(
        key: ValueKey(pack),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          uiClick?.call();
          _set(() => table.cardPack = pack);
          CardArt.use(pack);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: chosen ? Palette.cloth : Palette.well,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: chosen ? Palette.gold : Palette.wellEdge,
              width: 3,
            ),
          ),
          child: Column(
            spacing: 4,
            children: [
              AspectRatio(
                aspectRatio: 1.15,
                child: Image.asset(pack.preview, fit: BoxFit.contain),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  pack.label,
                  style: Fonts.display(
                    16,
                    color: chosen ? Palette.gold : Palette.card,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _volume(
    IconData icon,
    String label,
    double value,
    ValueChanged<double> onChanged, {
    VoidCallback? onEnd,
  }) => Row(
    children: [
      Icon(icon, color: Palette.gold, size: 26),
      const SizedBox(width: 8),
      SizedBox(
        width: 74,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(label, style: Fonts.body(16, strong: true)),
        ),
      ),
      Expanded(
        child: SliderTheme(
          data: const SliderThemeData(
            trackHeight: 10,
            activeTrackColor: Palette.gold,
            inactiveTrackColor: Palette.wellEdge,
            thumbColor: Palette.card,
            overlayColor: Color(0x33FFC93C),
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: 12,
              elevation: 4,
            ),
            trackShape: RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: value,
            semanticFormatterCallback: (v) => '$label ${(v * 100).round()} %',
            onChanged: onChanged,
            onChangeEnd: (_) {
              session.save();
              onEnd?.call();
            },
          ),
        ),
      ),
    ],
  );
}

/// A value between two buttons.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.name,
    required this.index,
    required this.count,
    required this.onChanged,
    required this.child,
  });

  final String name;
  final int index;
  final int count;
  final ValueChanged<int> onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconGameButton(
        key: Key('$name-previous'),
        icon: Icons.chevron_left_rounded,
        label: 'Moins',
        onPressed: index > 0 ? () => onChanged(index - 1) : null,
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
      IconGameButton(
        key: Key('$name-next'),
        icon: Icons.chevron_right_rounded,
        label: 'Plus',
        onPressed: index < count - 1 ? () => onChanged(index + 1) : null,
      ),
    ],
  );
}
