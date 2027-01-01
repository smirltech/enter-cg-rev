import 'package:material_ui/material_ui.dart';

import '../services/game_audio.dart';
import '../services/session.dart';
import '../widgets/palette.dart';
import '../widgets/toast.dart';
import 'game_screen.dart';
import 'options_screen.dart';
import 'stats_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key, required this.session});

  final Session session;

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    session.audio.playMusic(Music.title);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    session.audio.playMusic(Music.title);
    session.audio.click(Click.play);
  }

  @override
  Widget build(BuildContext context) {
    final buttons = <(String, VoidCallback)>[
      ('Jouer', () => _open(GameScreen(session: session))),
      ('Statistique', () => _open(StatsScreen(table: session.table))),
      ('Configurer', () => _open(OptionsScreen(session: session))),
      ('Aide', () => showToast(context, 'Très bientôt')),
    ];
    return Scaffold(
      backgroundColor: Palette.titleBackground,
      body: MediaQuery.withNoTextScaling(
        child: LayoutBuilder(
          builder: (context, box) {
            final h = box.maxHeight;
            return Stack(
              children: [
                Positioned(
                  top: h * 0.1,
                  left: 0,
                  right: 0,
                  height: h * 0.4,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Image.asset(
                      'assets/images/cards_logo.png',
                      width: 186,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
                for (final (i, (label, onTap)) in buttons.indexed)
                  Positioned(
                    top: h * (0.55 + 0.1 * i),
                    left: 0,
                    right: 0,
                    height: h * 0.09,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _MenuButton(label: label, onTap: onTap),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: 235,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Palette.buttonFill,
          border: Border.all(color: Palette.red, width: 3),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 35,
            height: 1.1,
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
            color: Palette.blue,
            shadows: [Shadow(offset: Offset(1.5, 1.5), blurRadius: 1.5)],
          ),
        ),
      ),
    ),
  );
}
