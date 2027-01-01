import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../game/game_engine.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../table3d/table_game.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';
import '../widgets/toast.dart';
import 'game_overlays.dart';
import 'help_screen.dart';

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
  bool _paused = false;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    session.audio.playMusic(Music.table);
    engine = widget.engine ?? (GameEngine(session.table)..startHand());
    session.save();
    game = TableGame(
      engine,
      onChanged: _onChanged,
      onSound: session.audio.play,
      onDrawRefused: () => _tell(
        engine.drawnCard != null
            ? 'Jouez la carte piochée, ou passez.'
            : engine.followRank != null
            ? 'Ajoutez une carte de même valeur, ou passez.'
            : 'Vous pouvez jouer une carte de votre main.',
      ),
      onSelectRefused: () => _tell(
        engine.drawnCard != null
            ? 'Jouez la carte piochée, ou passez.'
            : engine.selection.isEmpty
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
    session.audio.softenMusic(false);
    session.save();
    super.dispose();
  }

  void _onChanged() {
    hideToast();
    setState(() {});
    session.save();
    _softenMusic();
  }

  void _softenMusic() => session.audio.softenMusic(
    _paused ||
        engine.phase == Phase.choosingSuit ||
        engine.phase == Phase.handOver,
  );

  void _pause(bool paused) => setState(() {
    hideToast();
    _paused = paused;
    game.paused = paused;
    _softenMusic();
  });

  void _quit() {
    hideToast();
    Navigator.of(context).pop();
  }

  /// The back button of the phone opens the pause instead of losing the hand.
  void _onBack() => engine.phase == Phase.handOver ? _quit() : _pause(!_paused);

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _onBack();
    },
    child: _table(),
  );

  Widget _table() => Scaffold(
    backgroundColor: Palette.clothDark,
    body: MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) {
          final insets = MediaQuery.viewPaddingOf(context);
          game.bottomMargin = 54 + insets.bottom;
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
              ..._overlays(box.biggest, insets),
              if (engine.phase == Phase.handOver)
                Positioned.fill(
                  child: HandOverPanel(
                    won: engine.userWonHand,
                    gameOver: session.table.isGameOver,
                    points: engine.handPoints,
                    myScore: session.table.myScore,
                    oppScore: session.table.oppScore,
                    limit: session.table.maxScore,
                    onContinue: game.nextHand,
                    onQuit: _quit,
                  ),
                ),
              if (engine.phase == Phase.choosingSuit)
                Positioned.fill(child: SuitChooser(onChosen: game.chooseSuit)),
              if (_paused)
                Positioned.fill(
                  child: PausePanel(
                    onResume: () => _pause(false),
                    onHelp: () =>
                        Navigator.of(context)
                            .push(gameRoute<void>(const HelpScreen())),
                    onQuit: _quit,
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );

  /// Everything drawn flat over the table.
  List<Widget> _overlays(Size size, EdgeInsets insets) {
    final table = session.table;
    final crowded = engine.myHand.length > TableGame.handSize;
    final selecting = engine.selection.isNotEmpty && !engine.isPlayingSelection;
    return [
      Positioned(
        left: 8,
        right: 8,
        top: insets.top + 8,
        child: Row(
          spacing: 8,
          children: [
            IconGameButton(
              icon: Icons.pause_rounded,
              label: 'Pause',
              onPressed: () => _pause(true),
            ),
            Expanded(
              child: PlayerBar(
                icon: Icons.smart_toy_rounded,
                name: 'Ordi',
                detail: table.level.label,
                score: table.oppScore,
                limit: table.maxScore,
                active: switch (engine.phase) {
                  Phase.oppPlaying ||
                  Phase.oppDrawing ||
                  Phase.oppChoosing ||
                  Phase.userPenalty => true,
                  _ => false,
                },
              ),
            ),
          ],
        ),
      ),
      Positioned(
        left: 8,
        right: 8,
        bottom: insets.bottom + 6,
        child: PlayerBar(
          icon: Icons.person_rounded,
          name: 'Vous',
          score: table.myScore,
          limit: table.maxScore,
          active: switch (engine.phase) {
            Phase.userTurn || Phase.choosingSuit || Phase.oppPenalty => true,
            _ => false,
          },
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: game.oppCountPosition.dy,
        child: IgnorePointer(
          child: Center(child: CardCount(engine.oppHand.length)),
        ),
      ),
      Positioned(
        left: 8,
        right: 8,
        top: game.myHandTop - 84,
        height: 46,
        child: Row(
          children: [
            _arrow(Icons.chevron_left_rounded, crowded, right: false),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 8,
                    children: [
                      IgnorePointer(child: CardCount(engine.myHand.length)),
                      if (selecting)
                        PlayButton(
                          count: engine.selection.length,
                          onPressed: game.playSelection,
                        )
                      else if (engine.phase == Phase.userTurn)
                        IgnorePointer(
                          child: TurnSign(
                            followRank: engine.followRank,
                            drawn: engine.drawnCard != null,
                          ),
                        ),
                      if (engine.canRelease &&
                          (!selecting || engine.drawnCard != null))
                        GameButton(
                          look: ButtonLook.wood,
                          height: 46,
                          onPressed: game.release,
                          child: const Text('Passer'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            _arrow(Icons.chevron_right_rounded, crowded, right: true),
          ],
        ),
      ),
    ];
  }

  Widget _arrow(IconData icon, bool visible, {required bool right}) => SizedBox(
    width: 46,
    child: visible
        ? IconGameButton(
            icon: icon,
            label: right ? 'Cartes suivantes' : 'Cartes précédentes',
            onPressed: () => game.rotateHand(right: right),
          )
        : null,
  );
}
