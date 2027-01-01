import 'dart:convert';
import 'dart:io';

import 'package:enter_cg/game/ai.dart';
import 'package:enter_cg/game/backdrop.dart';
import 'package:enter_cg/game/card_pack.dart';
import 'package:enter_cg/game/game_engine.dart';
import 'package:enter_cg/game/language.dart';
import 'package:enter_cg/game/playing_card.dart';
import 'package:enter_cg/game/table_look.dart';
import 'package:enter_cg/game/table_state.dart';
import 'package:enter_cg/l10n/texts.dart';
import 'package:enter_cg/main.dart';
import 'package:enter_cg/screens/about_screen.dart';
import 'package:enter_cg/screens/game_overlays.dart';
import 'package:enter_cg/screens/game_screen.dart';
import 'package:enter_cg/screens/options_screen.dart';
import 'package:enter_cg/screens/stats_screen.dart';
import 'package:enter_cg/services/photo_store.dart';
import 'package:enter_cg/table3d/card_art.dart';
import 'package:enter_cg/services/game_audio.dart';
import 'package:enter_cg/services/session.dart';
import 'package:enter_cg/services/table_store.dart';
import 'package:enter_cg/table3d/components.dart';
import 'package:enter_cg/table3d/table_art.dart';
import 'package:enter_cg/table3d/table_game.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A gallery with one picture.
class _OnePhoto extends PhotoStore {
  Uint8List? kept;
  int picked = 0;

  static final picture = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
    'WjR9awAAAABJRU5ErkJggg==',
  );

  @override
  Future<Uint8List?> load() async => kept;
  @override
  Future<Uint8List?> pick() async {
    picked++;
    return picture;
  }

  @override
  Future<void> save(Uint8List photo) async => kept = photo;
}

class _NoStore extends TableStore {
  @override
  Future<void> save(TableState table) async {}
}

/// Writes down what would be heard.
class _Ears extends GameAudio {
  final List<Sound> heard = [];
  bool soft = false;

  @override
  void play(Sound sound) => heard.add(sound);
  @override
  void softenMusic(bool soft) => this.soft = soft;
}

Session session({PhotoStore? photos, GameAudio? audio}) => Session(
  table: TableState(),
  store: _NoStore(),
  audio: audio ?? GameAudio(),
  photos: photos ?? _OnePhoto(),
);

/// The menu moves all the time: pumpAndSettle would never end.
Future<void> settleScreen(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  // The real letters, so that the tests see the real widths.
  setUpAll(() async {
    for (final (family, files) in const [
      ('LilitaOne', ['LilitaOne-Regular']),
      ('Nunito', ['Nunito-600', 'Nunito-800']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
      }
      await loader.load();
    }
  });

  void phone(WidgetTester tester, [Size size = const Size(400, 800)]) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  for (final (size, spoken) in const [
    (Size(320, 568), Language.french),
    (Size(320, 568), Language.english),
    (Size(360, 740), Language.french),
    (Size(800, 1280), Language.english),
  ]) {
    testWidgets('all screens fit on $size in ${spoken.label}', (tester) async {
      phone(tester, size);
      language.value = spoken;
      addTearDown(() => language.value = Language.french);
      await tester.pumpWidget(EnterCgApp(session: session()));
      for (final label in [
        tr.scores,
        tr.options,
        tr.rulesShort,
        tr.about,
        tr.play,
      ]) {
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        final list = find.byType(ListView);
        if (list.evaluate().isNotEmpty) {
          await tester.drag(list, const Offset(0, -2000));
          await tester.pump(const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
        }
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
    });
  }

  testWidgets('finished games are listed, the last one first', (tester) async {
    phone(tester, const Size(320, 568));
    final s = session()
      ..table.wins = 1
      ..table.losses = 1
      ..table.results = const [
        GameResult(id: 1, user: 305, comp: 40),
        GameResult(id: 2, user: 0, comp: 500),
      ];
    await tester.pumpWidget(MaterialApp(home: StatsScreen(table: s.table)));
    expect(find.text('50 %'), findsOneWidget);
    final first = tester.getTopLeft(find.textContaining('Partie 1')).dy;
    expect(
      tester.getTopLeft(find.textContaining('Partie 2')).dy,
      lessThan(first),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the phone back button pauses, then the game goes on', (
    tester,
  ) async {
    phone(tester, const Size(320, 568));
    await tester.pumpWidget(EnterCgApp(session: session()));
    await tester.tap(find.text('Jouer'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final game = tester
        .widget<GameWidget<TableGame>>(find.byType(GameWidget<TableGame>))
        .game!;
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pause'), findsOneWidget);
    expect(game.paused, isTrue);
    await tester.tap(find.text('Reprendre'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pause'), findsNothing);
    expect(game.paused, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Quitter la manche'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Scores'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('resetting also refreshes the level and the limit', (
    tester,
  ) async {
    phone(tester);
    final s = session()..table.maxScore = 500;
    await tester.pumpWidget(EnterCgApp(session: s));
    await tester.tap(find.text('Options'));
    await settleScreen(tester);
    expect(find.text('500 points'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await settleScreen(tester);
    await tester.tap(find.text('Effacer les scores'));
    await settleScreen(tester);
    await tester.tap(find.text('Annuler'));
    await settleScreen(tester);
    expect(s.table.maxScore, 500);
    await tester.tap(find.text('Effacer les scores'));
    await settleScreen(tester);
    await tester.tap(find.text('Effacer'));
    await settleScreen(tester);
    expect(s.table.maxScore, 300);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('choosing a level and a card pack', (tester) async {
    phone(tester, const Size(360, 740));
    final s = session();
    await tester.pumpWidget(EnterCgApp(session: s));
    await tester.tap(find.text('Options'));
    await settleScreen(tester);
    for (var i = 1; i < AiLevel.values.length; i++) {
      await tester.tap(find.byKey(const Key('level-next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(s.table.level, AiLevel.legend);
    expect(find.textContaining('7 cartes'), findsOneWidget);
    await tester.ensureVisible(find.text('Grands signes'));
    await tester.tap(find.text('Grands signes'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.table.cardPack, CardPack.large);
    expect(tester.takeException(), isNull);
  });

  testWidgets('choosing a background, then a photo', (tester) async {
    phone(tester, const Size(320, 568));
    final photos = _OnePhoto();
    final s = session(photos: photos);
    await tester.pumpWidget(MaterialApp(home: OptionsScreen(session: s)));
    Future<void> choose(Backdrop backdrop) async {
      final tile = find.byKey(ValueKey(backdrop));
      await tester.scrollUntilVisible(tile, 100);
      await tester.ensureVisible(tile);
      await settleScreen(tester);
      await tester.runAsync(() async {
        await tester.tap(tile);
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await settleScreen(tester);
    }

    await choose(Backdrop.beach);
    expect(s.table.backdrop, Backdrop.beach);
    expect(CardArt.backdrop?.width, 1200);
    await choose(Backdrop.photo);
    expect(s.table.backdrop, Backdrop.photo);
    expect(CardArt.backdrop?.width, 1);
    expect(photos.kept, _OnePhoto.picture);
    expect(find.text('Changer'), findsOneWidget);

    // The photo is remembered; touching it again opens the gallery.
    await choose(Backdrop.garden);
    await choose(Backdrop.photo);
    expect(photos.picked, 1);
    await choose(Backdrop.photo);
    expect(photos.picked, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the touched deck stays selected until its card leaves', (
    tester,
  ) async {
    phone(tester);
    final s = session();
    final e = GameEngine(s.table);
    e.myHand.add(const PlayingCard(Suit.club, 9));
    e.oppHand.addAll(const [
      PlayingCard(Suit.club, 3),
      PlayingCard(Suit.club, 4),
    ]);
    e.discard.add(const PlayingCard(Suit.heart, 13));
    e.deck.addAll([for (var r = 3; r < 8; r++) PlayingCard(Suit.diamond, r)]);
    e
      ..validRank = 13
      ..validSuit = Suit.heart;
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(session: s, engine: e),
      ),
    );
    final game = tester
        .widget<GameWidget<TableGame>>(find.byType(GameWidget<TableGame>))
        .game!;
    Future<void> settle(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle(60);
    final deck = game.children.whereType<DeckComponent>().single;
    final at = game.camera3d.project(TableGame.deckPose(4).position);

    // Sliding away from the deck, upwards, changes nothing.
    final finger = await tester.startGesture(at);
    await settle(2);
    expect(deck.selected, isTrue);
    await finger.moveTo(const Offset(200, 60));
    await finger.up();
    await settle(2);
    expect(deck.selected, isFalse);
    expect(e.phase, Phase.userTurn);

    await tester.tapAt(at);
    await settle(6);
    expect(e.phase, Phase.userDrawing);
    expect(deck.selected, isTrue);
    expect(deck.topPose.position.y, greaterThan(0.2));
    await settle(10);
    expect(e.myHand, hasLength(2));
    expect(deck.selected, isFalse);
    await settle(60);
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
    expect(find.byType(PlayButton), findsNothing);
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
    expect(find.byType(PlayButton), findsNothing);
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
    expect(
      find.text('Vous pouvez jouer une carte de votre main.'),
      findsOneWidget,
    );
    await settle(80);

    // A card dropped away from the pile comes back.
    await tester.dragFrom(
      shown(const PlayingCard(club, 9)).screenBounds.center,
      const Offset(20, -60),
    );
    await settle();
    expect(e.myHand, hasLength(2));

    await drag(const PlayingCard(Suit.heart, 8));
    expect(find.text('Choisissez la couleur'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('suit-$club')));
    await settle();
    expect(e.phase, Phase.userTurn);

    await drag(const PlayingCard(club, 9));
    expect(find.text('Manche gagnée !'), findsOneWidget);
    expect(find.text('Vous gagnez 4 points'), findsOneWidget);
    await settle(10);
    await tester.tap(find.text('Manche suivante'));
    await tester.pump();
    expect(s.table.myScore, 4);
    expect(e.phase, Phase.userTurn);
  });

  testWidgets('each event of the game has its sound', (tester) async {
    phone(tester, const Size(400, 800));
    const club = Suit.club;
    final ears = _Ears();
    final s = session(audio: ears);
    final e = GameEngine(s.table..myTurn = true)..startHand();
    e.myHand
      ..clear()
      ..addAll(const [PlayingCard(club, 2), PlayingCard(club, 9)]);
    e.oppHand
      ..clear()
      ..add(const PlayingCard(Suit.heart, 4));
    e.discard
      ..clear()
      ..add(const PlayingCard(club, 5));
    e.deck.removeWhere(
      (c) => [...e.myHand, ...e.oppHand, ...e.discard].contains(c),
    );
    e
      ..validSuit = club
      ..validRank = 5;
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(session: s, engine: e),
      ),
    );
    Future<void> settle(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle(80);
    expect(ears.heard.first, Sound.shuffle);
    expect(ears.heard.where((x) => x == Sound.slide), hasLength(3));
    expect(ears.heard.last, Sound.place);

    final game = tester
        .widget<GameWidget<TableGame>>(find.byType(GameWidget<TableGame>))
        .game!;
    Offset at(PlayingCard card) => game.children
        .whereType<CardComponent>()
        .firstWhere((c) => c.card == card)
        .screenBounds
        .center;

    // Two cards selected, the second taken out, then the attack is played.
    ears.heard.clear();
    await tester.tapAt(at(const PlayingCard(club, 2)));
    await settle(8);
    await tester.tapAt(at(const PlayingCard(club, 9)));
    await settle(8);
    await tester.tapAt(at(const PlayingCard(club, 9)));
    await settle(8);
    expect(ears.heard, [Sound.pick, Sound.pick, Sound.unpick]);
    ears.heard.clear();
    await tester.tap(find.textContaining('Jouer'));
    await settle(40);
    expect(ears.heard, [Sound.place, Sound.attack, Sound.slide, Sound.slide]);
    expect(ears.soft, isFalse);

    // The deck refuses while a card can be played.
    ears.heard.clear();
    await tester.tapAt(game.camera3d.project(TableGame.deckPose(30).position));
    await settle(4);
    expect(ears.heard, [Sound.pick, Sound.refuse]);

    ears.heard.clear();
    await tester.dragFrom(
      at(const PlayingCard(club, 9)),
      game.pileBounds.center - at(const PlayingCard(club, 9)),
    );
    await settle(20);
    expect(ears.heard, [Sound.place, Sound.handWon]);
    expect(ears.soft, isTrue);
  });

  testWidgets('a drawn card that fits is raised, and can be kept', (
    tester,
  ) async {
    phone(tester, const Size(320, 568));
    final s = session();
    final e = GameEngine(s.table);
    e.myHand.add(const PlayingCard(Suit.club, 3));
    e.oppHand.add(const PlayingCard(Suit.club, 4));
    e.discard.add(const PlayingCard(Suit.heart, 13));
    e.deck.addAll([for (var r = 3; r < 8; r++) PlayingCard(Suit.heart, r)]);
    e
      ..validRank = 13
      ..validSuit = Suit.heart;
    await tester.pumpWidget(
      MaterialApp(
        home: GameScreen(session: s, engine: e),
      ),
    );
    final game = tester
        .widget<GameWidget<TableGame>>(find.byType(GameWidget<TableGame>))
        .game!;
    Future<void> settle(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await settle(60);
    await tester.tapAt(game.camera3d.project(TableGame.deckPose(4).position));
    await settle(25);
    expect(e.drawnCard, const PlayingCard(Suit.heart, 3));
    expect(find.text('Jouer'), findsOneWidget);
    await tester.tap(find.text('Passer'));
    await settle(4);
    expect(e.myHand, hasLength(2));
    expect(e.table.myTurn, isFalse);
    expect(tester.takeException(), isNull);
    await settle(80);
  });

  testWidgets('every table can be chosen', (tester) async {
    phone(tester);
    final s = session();
    addTearDown(() => TableArt.look = TableLook.green);
    await tester.pumpWidget(MaterialApp(home: OptionsScreen(session: s)));
    for (final look in TableLook.values) {
      await tester.scrollUntilVisible(find.byKey(ValueKey(look)), 200);
      await tester.ensureVisible(find.byKey(ValueKey(look)));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey(look)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(s.table.look, look);
      expect(TableArt.look, look);
      expect(TableArt.image.width, 1300);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the language changes at once, and is remembered', (
    tester,
  ) async {
    phone(tester);
    addTearDown(() => language.value = Language.french);
    final s = session();
    await tester.pumpWidget(EnterCgApp(session: s));
    expect(find.text('Jouer'), findsOneWidget);
    await tester.tap(find.text('Options'));
    await settleScreen(tester);
    await tester.tap(find.text('English'));
    await settleScreen(tester);
    expect(find.text('Score to reach'), findsOneWidget);
    expect(s.table.language, Language.english);
    await tester.tap(find.bySemanticsLabel('Back'));
    await settleScreen(tester);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Novice level'), findsOneWidget);

    await tester.tap(find.text('About'));
    await settleScreen(tester);
    expect(find.text('Francis Nduba Numbi'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Licences'), 300);
    await settleScreen(tester);
    await tester.tap(find.text('Licences'));
    await settleScreen(tester);
    expect(find.byType(LicensePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('the About page shows the version of the app', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: $appVersion+'),
    );
  });
}
