import 'package:material_ui/material_ui.dart';

import '../game/ai.dart';
import '../game/card_pack.dart';
import '../game/table_state.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../table3d/card_art.dart';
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

  void _reset() {
    setState(table.reset);
    session.save();
    showToast(context, 'Statistiques réinitialisées');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.optionsBackground,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _line(
            'Réinitialiser :',
            FilledButton.tonal(
              onPressed: _reset,
              child: const Text('Réinitialiser'),
            ),
          ),
          _line(
            'Score maximum :',
            _dropDown<int>(
              key: const Key('maxScore'),
              value: table.maxScore,
              items: {for (final s in TableState.maxScoreChoices) s: '$s'},
              onChanged: (v) => table.maxScore = v,
            ),
          ),
          const SizedBox(height: 10),
          const _Label('Volume de la musique :'),
          Slider(
            value: table.musicVolume,
            onChanged: (v) {
              setState(() => table.musicVolume = v);
              session.audio.setMusicVolume(v);
            },
            onChangeEnd: (_) => session.save(),
          ),
          const _Label('Volume des clics :'),
          Slider(
            value: table.clickVolume,
            onChanged: (v) {
              setState(() => table.clickVolume = v);
              session.audio.setClickVolume(v);
            },
            onChangeEnd: (_) {
              session.save();
              session.audio.click(Click.play);
            },
          ),
          _line(
            'Niveau :',
            _dropDown<AiLevel>(
              key: const Key('level'),
              value: table.level,
              items: {for (final l in AiLevel.values) l: l.label},
              onChanged: (v) => table.level = v,
            ),
          ),
          Text(
            '${table.level.description} '
            '${table.level.startingHand} cartes au départ.',
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 14),
          const _Label('Jeu de cartes :'),
          const SizedBox(height: 6),
          Row(
            spacing: 8,
            children: [
              for (final pack in CardPack.values)
                Expanded(child: _packChoice(pack)),
            ],
          ),
        ],
      ),
    ),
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
          setState(() => table.cardPack = pack);
          CardArt.use(pack);
          session.save();
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: chosen ? Palette.white : Palette.dropDown,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: chosen ? Palette.blue : Colors.transparent,
              width: 2.5,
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
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String label, Widget control) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        _Label(label),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: control),
        ),
      ],
    ),
  );

  Widget _dropDown<T>({
    required Key key,
    required T value,
    required Map<T, String> items,
    required void Function(T) onChanged,
  }) => Container(
    color: Palette.dropDown,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: DropdownButton<T>(
      key: key,
      value: value,
      underline: const SizedBox(),
      dropdownColor: Palette.dropDown,
      style: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 22,
        color: Palette.black,
        fontWeight: FontWeight.bold,
        fontStyle: FontStyle.italic,
      ),
      items: [
        for (final MapEntry(key: item, value: text) in items.entries)
          DropdownMenuItem(value: item, child: Text(text)),
      ],
      onChanged: (v) {
        if (v == null) return;
        setState(() => onChanged(v));
        session.save();
      },
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
  );
}
