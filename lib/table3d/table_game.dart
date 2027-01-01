import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart' hide Matrix4, Vector3;
import 'package:vector_math/vector_math_64.dart' hide Vector2;

import '../game/game_engine.dart';
import '../game/playing_card.dart';
import '../services/game_audio.dart';
import 'camera.dart';
import 'card_art.dart';
import 'components.dart';
import 'pose.dart';

/// The 3D table, made with Flame.
///
/// [GameEngine] holds the rules. This class gives each card its place, lets it
/// travel there, and tells the engine when a movement is over.
class TableGame extends FlameGame {
  TableGame(
    this.engine, {
    required this.onChanged,
    required this.onSound,
    required this.onDrawRefused,
    required this.onSelectRefused,
  });

  /// Cards visible at once in the player's hand.
  static const handSize = 7;

  /// Cards drawn one by one on top of the discard pile.
  static const looseCards = 9;

  final GameEngine engine;

  /// Called after every change of the game.
  final VoidCallback onChanged;
  final void Function(Sound sound) onSound;
  final VoidCallback onDrawRefused;

  /// The tapped card cannot be played, or not after the selected ones.
  final VoidCallback onSelectRefused;

  final TableCamera camera3d = TableCamera();
  final Map<PlayingCard, CardComponent> _cards = {};
  final Map<PlayingCard, double> _pileRolls = {};
  final Random _random = Random();

  /// Sounds waiting for the cards to get there, with the seconds left.
  final List<(double, Sound)> _sounds = [];

  /// The deck is shuffled before the cards leave it.
  static const _shuffleTime = 0.5;

  /// Seconds before the next automatic step.
  double _wait = 0;

  /// The card under the finger. It is [_dragged] only once the finger moves:
  /// a simple tap selects it.
  PlayingCard? _pressed;
  Offset _pressedAt = Offset.zero;
  static const _dragStart = 10.0;

  PlayingCard? _dragged;
  Offset _finger = Offset.zero;
  bool _deckPressed = false;
  final DeckComponent _deck = DeckComponent();

  static const _thickness = 0.011;

  /// Place of the [index]-th card of the deck, from the bottom.
  static Pose deckPose(int index) =>
      Pose.flat(Vector3(-0.78, index * _thickness, -0.5), faceUp: false);

  static Pose discardPose(int index, {double roll = 0}) => Pose.flat(
    Vector3(0.78, index * _thickness, -0.5),
    faceUp: true,
    roll: roll,
  );

  Pose _oppPose(int index, int count) {
    final step = count < 2 ? 0.0 : min(0.36, 3.1 / (count - 1));
    final offset = index - (count - 1) / 2;
    final bend = count < 2 ? 0.0 : offset / (count - 1);
    return Pose.looking(
      Vector3(offset * step, 0.92 - bend * bend * 0.3, -3.55 + index * 0.012),
      normal: Vector3(0, 0.28, -1),
      up: Vector3(0, 1, 0),
      roll: bend * 0.45,
    );
  }

  Pose _myPose(int index, int count, {bool raised = false}) {
    final w = camera3d.size.width;
    final step = w * 0.125;
    final offset = index - (count - 1) / 2;
    final bend = offset / 3;
    final screen = Offset(
      w / 2 + offset * step,
      camera3d.size.height - bottomMargin - w * (0.2 - bend * bend * 0.035),
    );
    return Pose.looking(
      camera3d.unproject(screen, 7.2 - index * 0.01) +
          camera3d.up * (raised ? 0.24 : 0),
      normal: camera3d.forward * -1 + camera3d.up * 0.12,
      up: camera3d.up,
      roll: -bend * 0.14,
    );
  }

  /// Room for the scores and the gesture bar, under the player's hand.
  double bottomMargin = 40;

  @override
  Color backgroundColor() => const Color(0xFF2F7D22);

  @override
  Future<void> onLoad() async {
    addAll([
      BackdropComponent()..priority = 0,
      TableTopComponent()..priority = 1,
      _deck..priority = 2,
      DiscardBlockComponent()..priority = 3,
      RequestedSuitComponent()..priority = 290,
    ]);
    _arrange(dealing: true);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    camera3d.resize(Size(size.x, size.y));
    if (isLoaded) _arrange();
  }

  /// Whether [card] lies on other cards of the discard pile.
  bool isOnPile(PlayingCard card) {
    final index = engine.discard.indexOf(card);
    return index >= 0 && index < engine.discard.length - 1;
  }

  /// Deals the next hand.
  void nextHand() {
    for (final c in _cards.values) {
      c.removeFromParent();
    }
    _cards.clear();
    _pileRolls.clear();
    engine
      ..closeHand()
      ..startHand();
    _arrange(dealing: true);
    onChanged();
  }

  void chooseSuit(int suit) => _change(() => engine.requestSuit(suit));

  /// The user keeps the other cards for later.
  void release() {
    if (_acceptsInput && engine.canRelease) _change(engine.release);
  }

  void rotateHand({required bool right}) =>
      _change(() => engine.rotateHand(right: right));

  void _change(VoidCallback change) {
    final top = engine.discard.firstOrNull;
    final cards = engine.myHand.length + engine.oppHand.length;
    final suit = engine.requestedSuit;
    final wasFlying = engine.phase == Phase.oppPlaying;
    final wasOver = engine.phase == Phase.handOver;
    change();
    if (engine.discard.firstOrNull != top) {
      // The computer's card has just landed; the user's is on its way.
      final landing = wasFlying ? 0.0 : 0.2;
      _sounds.add((landing, Sound.place));
      if (engine.phase == Phase.oppPenalty ||
          engine.phase == Phase.userPenalty) {
        _sounds.add((landing + 0.1, Sound.attack));
      }
    }
    if (engine.myHand.length + engine.oppHand.length > cards) {
      _sounds.add((0, Sound.slide));
    }
    if (engine.requestedSuit != null && engine.requestedSuit != suit) {
      _sounds.add((wasFlying ? 0.25 : 0, Sound.suit));
    }
    if (engine.phase == Phase.handOver && !wasOver) {
      final won = engine.userWonHand;
      _sounds.add((
        0.45,
        engine.table.isGameOver
            ? (won ? Sound.gameWon : Sound.gameLost)
            : (won ? Sound.handWon : Sound.handLost),
      ));
    }
    _arrange();
    onChanged();
  }

  void _playSounds(double dt) {
    final due = [
      for (final (left, sound) in _sounds)
        if (left <= dt) sound,
    ];
    final later = [
      for (final (left, sound) in _sounds)
        if (left > dt) (left - dt, sound),
    ];
    _sounds
      ..clear()
      ..addAll(later);
    due.forEach(onSound);
  }

  @override
  void update(double dt) {
    super.update(dt);
    _playSounds(dt);
    final dragged = _cards[_dragged];
    if (dragged != null) {
      final lifted = _finger - Offset(0, camera3d.size.width * 0.1);
      dragged.follow(
        Pose.looking(
          camera3d.unproject(lifted, 6.6),
          normal: camera3d.forward * -1 + Vector3(0, 0.35, 0),
          up: camera3d.up,
        ),
        dt,
      );
    }
    if (_wait > 0) {
      _wait -= dt;
      return;
    }
    if (_runsAlone(engine.phase)) {
      _change(engine.completeStep);
    } else if (engine.isPlayingSelection && engine.phase == Phase.userTurn) {
      playSelection();
    }
  }

  /// Plays the selected cards, one after the other.
  void playSelection() {
    if (engine.phase != Phase.userTurn || engine.selection.isEmpty) return;
    _change(engine.playNextSelected);
  }

  static bool _runsAlone(Phase phase) => switch (phase) {
    Phase.userTurn || Phase.choosingSuit || Phase.handOver => false,
    _ => true,
  };

  /// Sends every card to its place, and decides how long to wait.
  void _arrange({bool dealing = false}) {
    final discard = engine.discard;
    final mine = engine.myHand;
    final theirs = engine.oppHand;
    final moving = engine.movingCard;
    final shown = <PlayingCard>{};

    void place(
      PlayingCard card,
      Pose pose,
      int priority, {
      double duration = 0.42,
      double arc = 0,
      double delay = 0,
    }) {
      shown.add(card);
      var component = _cards[card];
      if (component == null) {
        // New cards come out of the deck.
        final selected = _deck.selected && engine.myHand.contains(card);
        component = CardComponent(
          card,
          selected ? _deck.topPose : deckPose(engine.deck.length),
        );
        if (selected) _deck.release();
        _cards[card] = component;
        add(component);
      }
      component.priority = priority;
      if (card == _dragged) return;
      component.moveTo(pose, duration: duration, arc: arc, delay: delay);
    }

    double turn(int i, int player) =>
        dealing ? _shuffleTime + (i * 2 + player) * 0.11 : 0;

    if (dealing) {
      _sounds
        ..clear()
        ..add((0, Sound.shuffle))
        ..addAll([
          for (var i = 0; i < mine.length + theirs.length; i++)
            (_shuffleTime + i * 0.11, Sound.slide),
          (
            _shuffleTime + (mine.length + theirs.length) * 0.11 + 0.2,
            Sound.place,
          ),
        ]);
    }

    // The top of the pile; the cards below are hidden by it.
    final depth = min(discard.length, looseCards);
    for (var i = depth - 1; i >= 0; i--) {
      final card = discard[i];
      final roll = _pileRolls.putIfAbsent(
        card,
        () => (_random.nextDouble() - 0.5) * 0.32,
      );
      place(
        card,
        discardPose(discard.length - 1 - i, roll: roll),
        100 - i,
        duration: 0.3,
        delay: dealing
            ? _shuffleTime + (mine.length + theirs.length) * 0.11
            : 0,
      );
    }
    for (final (i, card) in theirs.indexed) {
      place(
        card,
        _oppPose(i, theirs.length),
        20 + i,
        arc: dealing ? 0.5 : 0.3,
        delay: turn(i, 1),
      );
    }
    for (final (i, card) in mine.indexed) {
      place(
        card,
        // Cards that do not fit wait outside, on the right.
        i < handSize
            ? _myPose(
                i,
                min(mine.length, handSize),
                raised: engine.selection.contains(card),
              )
            : _myPose(handSize + 3, handSize),
        300 + i,
        duration: engine.phase == Phase.userTurn && !dealing ? 0.2 : 0.42,
        delay: turn(i, 0),
      );
    }
    if (moving != null) {
      final roll = _pileRolls[moving] = (_random.nextDouble() - 0.5) * 0.32;
      place(
        moving,
        discardPose(discard.length, roll: roll),
        200,
        duration: 0.6,
        arc: 1.2,
        delay: 0.35,
      );
    }
    _cards.removeWhere((card, component) {
      if (shown.contains(card)) return false;
      component.removeFromParent();
      return true;
    });
    if (_dragged != null && !mine.contains(_dragged)) _dragged = null;

    _wait = dealing
        ? _shuffleTime + (mine.length + theirs.length) * 0.11 + 0.5
        : switch (engine.phase) {
            Phase.oppPlaying => 0.97,
            Phase.oppDrawing => 0.45,
            // The drawn card reaches the computer's hand first.
            Phase.oppChoosing => 0.5,
            // Time to see the deck answer the touch.
            Phase.userDrawing => 0.6,
            Phase.oppPenalty || Phase.userPenalty => 0.32,
            // Lets each selected card land before the next one leaves.
            Phase.userTurn when engine.isPlayingSelection => 0.4,
            _ => 0,
          };
  }

  bool get _acceptsInput =>
      engine.phase == Phase.userTurn &&
      !engine.isPlayingSelection &&
      _wait <= 0;

  void pointerDown(Offset at) {
    _deckPressed = false;
    if (!_acceptsInput) return;
    for (final card in engine.myHand.take(handSize).toList().reversed) {
      final component = _cards[card];
      if (component != null && component.containsScreenPoint(at)) {
        _pressed = card;
        _pressedAt = _finger = at;
        return;
      }
    }
    _deckPressed = _deckBounds.contains(at);
    if (_deckPressed) {
      _deck.select(_onDeck(at));
      onSound(Sound.pick);
    }
  }

  void pointerMove(Offset at) {
    _finger = at;
    final card = _pressed;
    if (card == null || (at - _pressedAt).distance < _dragStart) return;
    _pressed = null;
    _dragged = card;
    _cards[card]?.priority = 900;
  }

  void pointerUp(Offset at) {
    final tapped = _pressed;
    final card = _dragged;
    _pressed = _dragged = null;
    if (tapped != null) {
      if (engine.toggleSelection(tapped)) {
        onSound(engine.selection.contains(tapped) ? Sound.pick : Sound.unpick);
        _change(() {});
      } else {
        onSound(Sound.refuse);
        onSelectRefused();
      }
    } else if (card != null) {
      final target = pileBounds;
      final held = _cards[card]!.screenBounds;
      final onPile = target.contains(at) || target.overlaps(held);
      if (onPile && engine.selection.contains(card)) {
        playSelection();
      } else if (onPile && engine.canPlay(card)) {
        engine.clearSelection();
        _change(() => engine.playUserCard(card));
      } else {
        _arrange();
      }
    } else if (_deckPressed) {
      // The card can also be pulled towards the hand.
      final wanted = _deckBounds.contains(at) || at.dy > _deckBounds.bottom;
      if (wanted && _acceptsInput && engine.canDraw) {
        // The deck stays selected until the card leaves.
        _change(engine.drawForUser);
      } else {
        _deck.deselect();
        if (wanted && _acceptsInput) {
          onSound(Sound.refuse);
          onDrawRefused();
        }
      }
    }
    _deckPressed = false;
  }

  void pointerCancel() {
    _pressed = null;
    if (_deckPressed) _deck.deselect();
    _deckPressed = false;
    if (_dragged == null) return;
    _dragged = null;
    _arrange();
  }

  /// From the centre of the deck's top card, in cards, y down.
  Offset _onDeck(Offset at) {
    final bounds = _bounds(deckPose(engine.deck.length));
    final from = at - bounds.center;
    return Offset(
      from.dx / bounds.width * CardArt.width,
      from.dy / bounds.height * CardArt.height,
    );
  }

  Rect get pileBounds => _bounds(discardPose(engine.discard.length));
  Rect get _deckBounds => _bounds(deckPose(engine.deck.length)).inflate(6);

  Rect _bounds(Pose pose) {
    final m = pose.matrix;
    Offset at(double x, double y) =>
        camera3d.project(m.transform3(Vector3(x, y, 0)));
    return Rect.fromPoints(
      at(-0.5, -0.725),
      at(0.5, 0.725),
    ).expandToInclude(Rect.fromPoints(at(-0.5, 0.725), at(0.5, -0.725)));
  }

  /// Where the screen shows the number of cards of the computer.
  Offset get oppCountPosition => camera3d.project(Vector3(0, 0, -2.75));

  /// Top of the player's hand.
  double get myHandTop =>
      camera3d.size.height - bottomMargin - camera3d.size.width * 0.37;
}
