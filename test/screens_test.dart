import 'package:enter_cg/game/ai.dart';
import 'package:enter_cg/game/card_pack.dart';
import 'package:enter_cg/game/game_engine.dart';
import 'package:enter_cg/game/playing_card.dart';
import 'package:enter_cg/game/table_state.dart';
import 'package:enter_cg/main.dart';
import 'package:enter_cg/screens/game_screen.dart';
import 'package:enter_cg/services/game_audio.dart';
import 'package:enter_cg/services/session.dart';
import 'package:enter_cg/services/table_store.dart';
import 'package:enter_cg/table3d/components.dart';
import 'package:enter_cg/table3d/table_game.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _NoStore extends TableStore {
  @override
  Future<void> save(TableState table) async {}
}

Session session() =>
    Session(table: TableState(), store: _NoStore(), audio: GameAudio());

void main() {
  void phone(WidgetTester tester, [Size size = const Size(400, 800)]) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  for (final size in const [Size(320, 568), Size(360, 740), Size(800, 1280)]) {
    testWidgets('all screens fit on $size', (tester) async {
      phone(tester, size);
      await tester.pumpWidget(EnterCgApp(session: session()));
      for (final label in ['Statistique', 'Configurer', 'Jouer']) {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.tap(find.text('Aide'));
      await tester.pump();
      expect(find.text('Très bientôt'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Très bientôt'), findsNothing);
    });
  }

  testWidgets('resetting also refreshes the level and the limit', (
    tester,
  ) async {
    phone(tester);
    final s = session()..table.maxScore = 500;
    await tester.pumpWidget(EnterCgApp(session: s));
    await tester.tap(find.text('Configurer'));
    await tester.pumpAndSettle();
    expect(find.text('500'), findsOneWidget);
    await tester.tap(find.text('Réinitialiser'));
    await tester.pump();
    expect(find.text('300'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('choosing a level and a card pack', (tester) async {
    phone(tester, const Size(360, 740));
    final s = session();
    await tester.pumpWidget(EnterCgApp(session: s));
    await tester.tap(find.text('Configurer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grands signes'));
    await tester.pump();
    expect(s.table.cardPack, CardPack.large);
    await tester.tap(find.byKey(const Key('level')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Légende').last);
    await tester.pumpAndSettle();
    expect(s.table.level, AiLevel.legend);
    expect(find.textContaining('7 cartes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping cards selects them in order, then Jouer plays them', (
    tester,
  ) async {
    phone(tester, const Size(320, 568));
    final s = session();
    final e = GameEngine(s.table);
    const ace = PlayingCard(Suit.spade, 1);
    const two = PlayingCard(Suit.spade, 2);
    const nine = PlayingCard(Suit.spade, 9);
    const other = PlayingCard(Suit.heart, 12);
    e.myHand.addAll(const [nine, two, other, ace]);
    e.oppHand.add(const PlayingCard(Suit.club, 3));
    e.discard.add(const PlayingCard(Suit.spade, 5));
    e.deck.addAll([for (var r = 3; r < 9; r++) PlayingCard(Suit.diamond, r)]);
    e
      ..validRank = 5
      ..validSuit = Suit.spade;
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(session: s, engine: e),
      ),
    );
    final game = tester
        .widget<GameWidget<TableGame>>(find.byType(GameWidget<TableGame>))
        .game!;
    Future<void> settle([int frames = 60]) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    CardComponent shown(PlayingCard card) => game.children
        .whereType<CardComponent>()
        .firstWhere((c) => c.card == card);
    Future<void> tapCard(PlayingCard card) async {
      final box = shown(card).screenBounds;
      await tester.tapAt(Offset(box.left + 14, box.center.dy));
      await settle(8);
    }

    await settle();
    expect(find.textContaining('Jouer'), findsNothing);
    final low = shown(ace).screenBounds.top;
    await tapCard(ace);
    expect(shown(ace).screenBounds.top, lessThan(low - 5));
    expect(find.text('Jouer'), findsOneWidget);
    await tapCard(two);
    await tapCard(nine);
    expect(e.selection, [ace, two, nine]);
    await tapCard(other);
    expect(find.text('Cette carte ne peut pas suivre.'), findsOneWidget);

    await tester.tap(find.text('Jouer (3)'));
    await settle();
    expect(e.myHand, [other]);
    expect(e.discard.take(3), [nine, two, ace]);
    expect(find.textContaining('Jouer'), findsNothing);
    expect(tester.takeException(), isNull);
    await settle();
  });

  testWidgets('dragging an eight to the pile, choosing a suit, winning', (
    tester,
  ) async {
    phone(tester);
    final s = session();
    final e = GameEngine(s.table);
    s.table.level = AiLevel.advanced;
    const club = Suit.club;
    e.myHand.addAll(const [PlayingCard(Suit.heart, 8), PlayingCard(club, 9)]);
    e.oppHand.addAll(const [PlayingCard(club, 3), PlayingCard(club, 4)]);
    e.discard.add(const PlayingCard(Suit.spade, 5));
    e.deck.add(const PlayingCard(Suit.diamond, 5));
    e
      ..validRank = 5
      ..validSuit = Suit.spade;
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(session: s, engine: e),
      ),
    );

    final game = tester
        .widget<GameWidget<TableGame>>(find.byType(GameWidget<TableGame>))
        .game!;
    Future<void> settle([int frames = 60]) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    CardComponent shown(PlayingCard card) => game.children
        .whereType<CardComponent>()
        .firstWhere((c) => c.card == card);

    Future<void> drag(PlayingCard card) async {
      final from = shown(card).screenBounds.centerLeft + const Offset(15, 0);
      await tester.dragFrom(from, game.pileBounds.center - from);
      await tester.pump();
    }

    await settle();

    // Tapping the deck is refused while a move exists.
    await tester.tapAt(game.camera3d.project(TableGame.deckPose(1).position));
    await tester.pump();
    expect(find.text('Vous avez un mouvement valide.'), findsOneWidget);
    await settle(80);

    // A card dropped away from the pile comes back.
    await tester.dragFrom(
      shown(const PlayingCard(club, 9)).screenBounds.center,
      const Offset(20, -60),
    );
    await settle();
    expect(e.myHand, hasLength(2));

    await drag(const PlayingCard(Suit.heart, 8));
    expect(find.text('Choisissez une couleur:'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('suit-$club')));
    await settle();
    expect(e.phase, Phase.userTurn);

    await drag(const PlayingCard(club, 9));
    expect(find.text('TERMINÉ'), findsOneWidget);
    expect(find.text('Vous obtenez 4 points!'), findsOneWidget);
    await tester.tap(find.text('TERMINÉ'));
    await tester.pump();
    expect(s.table.myScore, 4);
    expect(e.phase, Phase.userTurn);
  });
}
