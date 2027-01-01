import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../table3d/menu_scene.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';
import 'about_screen.dart';
import 'game_screen.dart';
import 'help_screen.dart';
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
    session.audio.playMusic(Music.menu);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(gameRoute<void>(screen));
    session.audio.playMusic(Music.menu);
    // The level and the scores may have changed.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final table = session.table;
    final started = table.myScore + table.oppScore > 0;
    return Scaffold(
      backgroundColor: Palette.clothDark,
      body: MediaQuery.withNoTextScaling(
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              const Positioned.fill(child: MenuScene()),
              // Makes the buttons stand out from the cloth.
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(0, 0.1),
                        end: Alignment.bottomCenter,
                        colors: [Color(0x0007331F), Color(0xE607331F)],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: max(
                  MediaQuery.viewPaddingOf(context).top + 8,
                  box.maxHeight * 0.06,
                ),
                left: 16,
                right: 16,
                height: box.maxHeight * 0.17,
                child: const FittedBox(child: GameLogo()),
              ),
              Positioned(
                left: 24,
                right: 24,
                bottom:
                    MediaQuery.viewPaddingOf(context).bottom +
                    box.maxHeight * 0.045,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      spacing: 14,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: GameButton(
                            height: 78,
                            radius: 22,
                            onPressed: () =>
                                _open(GameScreen(session: session)),
                            child: Column(
                              children: [
                                Text(
                                  tr.play,
                                  style: Fonts.display(34, color: Palette.ink),
                                ),
                                Text(
                                  started
                                      ? tr.runningScore(
                                          table.myScore,
                                          table.oppScore,
                                        )
                                      : tr.levelLine(table.level),
                                  style: Fonts.body(
                                    15,
                                    color: Palette.ink,
                                    strong: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          spacing: 8,
                          children: [
                            _second(
                              Icons.emoji_events_rounded,
                              tr.scores,
                              () => StatsScreen(table: table),
                            ),
                            _second(
                              Icons.tune_rounded,
                              tr.options,
                              () => OptionsScreen(session: session),
                            ),
                            _second(
                              Icons.menu_book_rounded,
                              tr.rulesShort,
                              () => const HelpScreen(),
                            ),
                            _second(
                              Icons.info_rounded,
                              tr.about,
                              () => const AboutScreen(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _second(IconData icon, String label, Widget Function() screen) =>
      Expanded(
        child: GameButton(
          look: ButtonLook.wood,
          height: 74,
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          onPressed: () => _open(screen()),
          child: Column(
            spacing: 2,
            children: [
              Icon(icon, size: 28, color: Palette.gold),
              Text(label, style: Fonts.display(18)),
            ],
          ),
        ),
      );
}

/// "Enter", then the two letters of the game on cards.
class GameLogo extends StatelessWidget {
  const GameLogo({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Enter CG',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Outlined('Enter', size: 74),
          const SizedBox(width: 12),
          Transform.rotate(
            angle: -0.1,
            child: const _LetterCard('C', Palette.red),
          ),
          Transform.translate(
            offset: const Offset(-6, 4),
            child: Transform.rotate(
              angle: 0.09,
              child: const _LetterCard('G', Color(0xFF15171C)),
            ),
          ),
        ],
      ),
    ),
  );
}

class _LetterCard extends StatelessWidget {
  const _LetterCard(this.letter, this.color);

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 66,
    height: 92,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: Palette.ink, width: 3),
      boxShadow: const [
        BoxShadow(
          color: Color(0x80000000),
          offset: Offset(0, 5),
          blurRadius: 5,
        ),
      ],
    ),
    child: Text(letter, style: Fonts.display(70, color: color)),
  );
}

class _Outlined extends StatelessWidget {
  const _Outlined(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    TextStyle stroke(double width) => Fonts.display(size).copyWith(
      color: null,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width
        ..color = Palette.ink,
    );
    return Stack(
      children: [
        Transform.translate(
          offset: const Offset(0, 5),
          child: Text(text, style: stroke(12)),
        ),
        Text(text, style: stroke(12)),
        Text(text, style: Fonts.display(size, color: Palette.gold)),
      ],
    );
  }
}
