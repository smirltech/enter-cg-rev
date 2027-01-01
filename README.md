# Enter CG

A card game inspired by Crazy Eights, one player against the computer. This is
the Flutter version of the Android game
[EnterCG](https://github.com/francisnnumbi/EnterCG), written in Java in 2017.
The pictures, sounds, texts (in French) and rules come from the original. The
table is now in 3D, made with [Flame](https://flame-engine.org).

## Rules

Drag a card onto the pile. It must match the suit or the rank of the top card.
Without a playable card, tap the deck to draw one, which ends your turn.

| Card | Effect |
| --- | --- |
| Ace | You play again |
| 2 | The other player draws 2 cards, you play again |
| 10 | The other player draws 4 cards, you play again |
| Joker | Goes on anything; the other player draws 5 cards, you play again. Any card can follow |
| 8 | Goes on anything; you choose the suit to follow |

Whoever empties their hand scores the cards left to the other: face value, 10
for a jack, queen or king, 25 for an eight, 50 for a joker. The first to reach
the score limit (300 by default) wins the game.

The level (0 to 4) sets the number of cards dealt, from 3 to 7.

## Run it

Made with Flutter 3.50.4.

```sh
flutter pub get
flutter run
flutter test
flutter build apk --release --target-platform android-arm64
```

The release build is signed with the debug key. Before publishing on a store,
set your own key in `android/app/build.gradle.kts`.

## Code

- `lib/game`: rules, computer player and scores, without any drawing code
- `lib/table3d`: the Flame game: camera, table, cards and their movements
- `lib/screens`: title, game (scores and messages over the table), options and
  statistics
- `lib/services`: saving and sounds
- `lib/widgets`: shared drawing pieces

## How the 3D works

Cards have a position and an orientation in space (`Pose`). `TableCamera` turns
them into a perspective transform for the canvas, so everything runs on the
stable Flame package, on every platform. `flame_3d` was left out because it is
still experimental and its authors advise against using it in production.

## Differences from the Java version

- Nothing can be played while cards are moving. Before, a quick player could
  play during a penalty draw or the computer's second turn.
- The statistics screen no longer crashes before the first finished game.
- One music track plays at a time, clicks are heard every time, and the music
  volume changes at once.
- Resetting the statistics also refreshes the level and score limit shown.
- The table, cards and movements are in 3D, and "Votre Tour" shows when it is your
  turn.
- With more than seven cards, the visible ones always fit on the screen.
- A finished game is recorded even if you leave before continuing.

As in the Java version, the computer always uses the "advanced" strategy,
whatever the level. The strategies planned for the other levels are written in
`lib/game/ai.dart`; set `GameEngine.aiFollowsLevel` to `true` to use them.
