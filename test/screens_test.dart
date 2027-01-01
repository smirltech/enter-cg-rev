import 'package:enter_cg/game/game_engine.dart';
import 'package:enter_cg/game/playing_card.dart';
import 'package:enter_cg/game/table_state.dart';
import 'package:enter_cg/main.dart';
import 'package:enter_cg/screens/game_screen.dart';
import 'package:enter_cg/screens/table_layout.dart';
import 'package:enter_cg/services/game_audio.dart';
import 'package:enter_cg/services/session.dart';
import 'package:enter_cg/services/table_store.dart';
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

  testWidgets('dragging an eight to the pile, choosing a suit, winning', (
    tester,
  ) async {
    phone(tester);
    final s = session();
    final e = GameEngine(s.table);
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

    final layout = TableLayout(const Size(400, 800));
    Future<void> drag(int index) async {
      final from = layout.myCard(index).topLeft + const Offset(20, 60);
      await tester.dragFrom(from, layout.discardCard(0).center - from);
      await tester.pump();
    }

    // Tapping the deck is refused while a move exists.
    await tester.tapAt(layout.deckCard(0).center);
    await tester.pump();
    expect(find.text('Vous avez un mouvement valide.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));

    await drag(0);
    expect(find.text('Choisissez une couleur:'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('suit-$club')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(e.phase, Phase.userTurn);

    await drag(0);
    expect(find.text('TERMINÉ'), findsOneWidget);
    expect(find.text('Vous obtenez 4 points!'), findsOneWidget);
    await tester.tap(find.text('TERMINÉ'));
    await tester.pump();
    expect(s.table.myScore, 4);
    expect(e.phase, Phase.userTurn);
  });
}
