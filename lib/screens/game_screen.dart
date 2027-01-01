import 'package:material_ui/material_ui.dart';

import '../game/game_engine.dart';
import '../game/playing_card.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../widgets/card_face.dart';
import '../widgets/palette.dart';
import '../widgets/toast.dart';
import 'game_overlays.dart';
import 'table_layout.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.session, this.engine});

  final Session session;

  /// Lets the tests supply a prepared game.
  final GameEngine? engine;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final GameEngine engine;
  late final AnimationController _flight;
  late TableLayout _layout;

  /// The card held by the finger, and where that finger is.
  PlayingCard? _dragged;
  Offset _finger = Offset.zero;
  int? _pointer;

  Session get session => widget.session;

  @override
  void initState() {
    super.initState();
    _flight = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _advance(engine.completeStep);
      });
    session.audio.playMusic(Music.game);
    engine = widget.engine ?? (GameEngine(session.table)..startHand());
    session.save();
    _startFlight();
  }

  @override
  void dispose() {
    _flight.dispose();
    if (engine.phase == Phase.handOver) engine.closeHand();
    session.save();
    super.dispose();
  }

  /// Runs a change of the game, then whatever follows from it.
  void _advance(VoidCallback change) {
    final before = engine.phase;
    setState(change);
    session.save();
    _startFlight();
    if (engine.phase != before) {
      session.audio.playMusic(switch (engine.phase) {
        Phase.choosingSuit || Phase.handOver => Music.pause,
        _ => Music.game,
      });
    }
  }

  void _startFlight() {
    final milliseconds = switch (engine.phase) {
      Phase.oppPlaying => 550,
      Phase.oppDrawing || Phase.userDrawing => 400,
      Phase.oppPenalty || Phase.userPenalty => 280,
      _ => 0,
    };
    if (milliseconds == 0) return;
    _flight
      ..duration = Duration(milliseconds: milliseconds)
      ..forward(from: 0);
  }

  void _onDown(PointerDownEvent event) {
    if (_pointer != null || engine.phase != Phase.userTurn) return;
    _pointer = event.pointer;
    final visible = engine.myHand.take(TableLayout.handSize).toList();
    // The last cards are drawn over the first ones.
    for (var i = visible.length - 1; i >= 0; i--) {
      if (_layout.myCard(i).contains(event.localPosition)) {
        setState(() {
          _dragged = visible[i];
          _finger = event.localPosition;
        });
        session.audio.click(Click.pick);
        return;
      }
    }
  }

  void _onMove(PointerMoveEvent event) {
    if (event.pointer != _pointer || _dragged == null) return;
    setState(() => _finger = event.localPosition);
  }

  void _onUp(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    final card = _dragged;
    final at = event.localPosition;

    if (card != null) {
      final onPile = _layout
          .draggedCard(at)
          .overlaps(_layout.discardCard(engine.discard.length - 1));
      if (onPile && engine.canPlay(card)) {
        session.audio.click(Click.play);
        _advance(() {
          _dragged = null;
          engine.playUserCard(card);
        });
      } else {
        setState(() => _dragged = null);
      }
    } else if (_layout
        .deckCard(0)
        .expandToInclude(_layout.deckCard(engine.deck.length))
        .contains(at)) {
      if (engine.canDraw) {
        session.audio.click(Click.pick);
        _advance(engine.drawForUser);
      } else {
        showToast(
          context,
          'Vous avez un mouvement valide.',
          long: true,
          // Just above the user's cards, so as not to hide them.
          bottom: _layout.size.height - _layout.myCountTop + 8,
        );
      }
    } else if (engine.myHand.length > TableLayout.handSize) {
      if (_layout.nextArrow.inflate(8).contains(at)) {
        setState(() => engine.rotateHand(right: true));
      } else if (_layout.previousArrow.inflate(8).contains(at)) {
        setState(() => engine.rotateHand(right: false));
      }
    }
  }

  void _onCancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    setState(() => _dragged = null);
  }

  void _nextHand() => _advance(() {
    engine
      ..closeHand()
      ..startHand();
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Palette.black,
    body: MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) {
          final insets = MediaQuery.viewPaddingOf(context);
          _layout = TableLayout(
            box.biggest,
            top: insets.top,
            bottom: insets.bottom,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  'assets/images/flower_menubackground.png',
                  fit: BoxFit.fill,
                ),
              ),
              ..._scores(),
              if (engine.phase == Phase.handOver)
                Center(
                  child: HandOverPanel(
                    message: _handOverMessage,
                    onContinue: _nextHand,
                  ),
                )
              else ...[
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _onDown,
                    onPointerMove: _onMove,
                    onPointerUp: _onUp,
                    onPointerCancel: _onCancel,
                    child: Stack(children: _table()),
                  ),
                ),
                if (engine.phase == Phase.choosingSuit)
                  Positioned.fill(
                    child: SuitChooser(
                      onChosen: (suit) =>
                          _advance(() => engine.requestSuit(suit)),
                    ),
                  ),
              ],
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

  List<Widget> _scores() {
    final table = session.table;
    final scale = _layout.textScale;
    final top = _layout.top;
    final bottom = _layout.bottom + 8;
    Widget chip(String text) => ScoreChip(text, scale: scale);
    return [
      Positioned(
        left: 5,
        top: top + 3,
        child: chip('Ordi Score: ${table.oppScore}'),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: top + 8,
        child: Center(child: chip('Niveau ${table.level.index}')),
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
    ];
  }

  List<Widget> _table() {
    final oppCount = engine.oppHand.length;
    final discard = engine.discard;
    final pile = _layout.discardCard(discard.length - 1);
    final requested = engine.requestedSuit;
    final visible = engine.myHand.take(TableLayout.handSize).toList();
    final scale = _layout.textScale;

    return [
      for (var i = 0; i < oppCount; i++)
        _card(_layout.oppCard(i, oppCount), null),
      for (var i = 0; i < engine.deck.length; i++)
        _card(_layout.deckCard(i), null),
      for (var i = 0; i < discard.length; i++)
        _card(_layout.discardCard(i), discard[discard.length - 1 - i]),
      if (requested != null)
        Positioned(
          left: pile.center.dx - 15,
          top: pile.top - 35,
          width: 30,
          height: 30,
          child: SuitIcon(requested),
        ),
      for (final (i, card) in visible.indexed)
        if (card != _dragged)
          _card(_layout.myCard(i), card, key: ValueKey('hand-${card.id}')),
      if (engine.myHand.length > TableLayout.handSize) ...[
        Positioned.fromRect(
          rect: _layout.nextArrow,
          child: Image.asset('assets/images/arrow_next.png'),
        ),
        Positioned.fromRect(
          rect: _layout.previousArrow,
          child: Image.asset('assets/images/arrow_prev.png'),
        ),
      ],
      Positioned(
        left: 25,
        top: _layout.top + 38,
        child: CardCount(oppCount, scale: scale),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: _layout.myCountTop,
        child: Center(child: CardCount(engine.myHand.length, scale: scale)),
      ),
      if (_flying case (final from, final to))
        AnimatedBuilder(
          animation: _flight,
          builder: (_, _) => _card(
            Rect.lerp(from, to, Curves.easeInOut.transform(_flight.value))!,
            engine.movingCard,
          ),
        ),
      if (_dragged case final card?) _card(_layout.draggedCard(_finger), card),
    ];
  }

  /// Start and end of the card in motion, if any.
  (Rect, Rect)? get _flying {
    final count = engine.oppHand.length;
    final deck = _layout.deckCard(engine.deck.length);
    final opponent = _layout.oppCard(0, count);
    return switch (engine.phase) {
      Phase.oppPlaying => (
        opponent,
        _layout.discardCard(engine.discard.length),
      ),
      Phase.oppDrawing || Phase.oppPenalty => (deck, opponent),
      Phase.userDrawing || Phase.userPenalty => (deck, _layout.myCard(0)),
      _ => null,
    };
  }

  Widget _card(Rect rect, PlayingCard? card, {Key? key}) =>
      Positioned.fromRect(key: key, rect: rect, child: CardFace(card));
}
