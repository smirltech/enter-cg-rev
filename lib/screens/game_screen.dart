import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_engine.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../table3d/table_game.dart';
import '../widgets/palette.dart';
import '../widgets/toast.dart';
import 'game_overlays.dart';

/// The Flame table, with the scores and messages over it.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.session, this.engine});

  final Session session;

  /// Lets the tests supply a prepared game.
  final GameEngine? engine;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameEngine engine;
  late final TableGame game;
  int? _pointer;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    session.audio.playMusic(Music.game);
    engine = widget.engine ?? (GameEngine(session.table)..startHand());
    session.save();
    game = TableGame(
      engine,
      onChanged: _onChanged,
      onPick: () => session.audio.click(Click.pick),
      onPlay: () => session.audio.click(Click.play),
      onDrawRefused: () => _tell('Vous avez un mouvement valide.'),
      onSelectRefused: () => _tell(
        engine.selection.isEmpty
            ? 'Cette carte ne peut pas être jouée.'
            : 'Cette carte ne peut pas suivre.',
      ),
    );
  }

  /// Just above the user's cards, so as not to hide them.
  void _tell(String message) => showToast(
    context,
    message,
    long: true,
    bottom: game.camera3d.size.height - game.myHandTop + 88,
  );

  @override
  void dispose() {
    if (engine.phase == Phase.handOver) engine.closeHand();
    session.save();
    super.dispose();
  }

  void _onChanged() {
    setState(() {});
    session.save();
    session.audio.playMusic(switch (engine.phase) {
      Phase.choosingSuit || Phase.handOver => Music.pause,
      _ => Music.game,
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.black,
    body: MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) {
          final insets = MediaQuery.viewPaddingOf(context);
          game.bottomMargin = 42 + insets.bottom;
          game.camera3d.resize(box.biggest);
          return Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  onPointerDown: (e) {
                    if (_pointer != null) return;
                    _pointer = e.pointer;
                    game.pointerDown(e.localPosition);
                  },
                  onPointerMove: (e) {
                    if (e.pointer == _pointer) {
                      game.pointerMove(e.localPosition);
                    }
                  },
                  onPointerUp: (e) {
                    if (e.pointer != _pointer) return;
                    _pointer = null;
                    game.pointerUp(e.localPosition);
                  },
                  onPointerCancel: (e) {
                    if (e.pointer != _pointer) return;
                    _pointer = null;
                    game.pointerCancel();
                  },
                  child: GameWidget(game: game),
                ),
              ),
              ..._scores(box.biggest, insets),
              if (engine.phase == Phase.handOver)
                Center(
                  child: HandOverPanel(
                    message: _handOverMessage,
                    onContinue: game.nextHand,
                  ),
                ),
              if (engine.phase == Phase.choosingSuit)
                Positioned.fill(child: SuitChooser(onChosen: game.chooseSuit)),
            ],
          );
        },
      ),
    ),
  );

  String get _handOverMessage {
    final table = session.table;
    if (engine.userWonHand) {
      return table.myScore >= table.maxScore
          ? "${table.myScore} points atteints. C'est gagné!"
          : 'Vous obtenez ${engine.handPoints} points!';
    }
    return table.oppScore >= table.maxScore
        ? "${table.oppScore} points atteints. C'est perdu!"
        : 'Ordi obtient ${engine.handPoints} points!';
  }

  List<Widget> _scores(Size size, EdgeInsets insets) {
    final table = session.table;
    // Shrinks the texts a little on narrow phones so that they do not overlap.
    final scale = (size.width / 400).clamp(0.7, 1.2);
    final top = insets.top;
    final bottom = insets.bottom + 8;
    Widget chip(String text) => ScoreChip(text, scale: scale);
    final showArrows = engine.myHand.length > TableGame.handSize;

    return [
      Positioned(
        left: 5,
        top: top + 3,
        child: chip('Ordi Score: ${table.oppScore}'),
      ),
      Positioned(
        left: 5,
        top: top + 33,
        child: chip('Niveau: ${table.level.label}'),
      ),
      Positioned(
        right: 5,
        top: top + 3,
        child: chip('Vos statistiques: ${table.winPercent}%'),
      ),
      Positioned(
        right: 5,
        top: top + 33,
        child: Row(
          spacing: 8,
          children: [
            chip('Gagné: ${table.wins}'),
            chip('Perdu: ${table.losses}'),
          ],
        ),
      ),
      Positioned(
        left: 5,
        bottom: bottom,
        child: chip('Mon Score: ${table.myScore}'),
      ),
      Positioned(
        right: 5,
        bottom: bottom,
        child: chip('Score Limite: ${table.maxScore}'),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: game.oppCountPosition.dy,
        child: IgnorePointer(
          child: Center(child: CardCount(engine.oppHand.length, scale: scale)),
        ),
      ),
      Positioned(
        left: 10,
        right: 10,
        top: game.myHandTop - 84,
        height: 44,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _arrow('arrow_prev', showArrows, right: false),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  spacing: 8,
                  children: [
                    IgnorePointer(
                      child: CardCount(engine.myHand.length, scale: scale),
                    ),
                    if (engine.selection.isNotEmpty &&
                        !engine.isPlayingSelection)
                      PlayButton(
                        count: engine.selection.length,
                        onPressed: game.playSelection,
                      )
                    else if (engine.phase == Phase.userTurn)
                      IgnorePointer(child: chip('Votre Tour')),
                  ],
                ),
              ),
            ),
            _arrow('arrow_next', showArrows, right: true),
          ],
        ),
      ),
    ];
  }

  Widget _arrow(String image, bool visible, {required bool right}) =>
      IgnorePointer(
        ignoring: !visible,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => game.rotateHand(right: right),
          child: SizedBox(
            width: 48,
            height: 36,
            child: visible ? Image.asset('assets/images/$image.png') : null,
          ),
        ),
      );
}
