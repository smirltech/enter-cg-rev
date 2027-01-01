# Enter CG

A card game inspired by Crazy Eights, one player against the computer. This is
the Flutter version of the Android game
[EnterCG](https://github.com/francisnnumbi/EnterCG), written in Java in 2017.
The garden and the base rules come from the original. The
table is now in 3D, made with [Flame](https://flame-engine.org).

## Rules

Drag a card onto the pile, or tap it and press "Jouer". It must match the suit or the rank of the top card.
Without a playable card, tap the deck to draw one. If it fits, play it at once or
keep it with "Passer"; otherwise your turn ends. The computer does the same.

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

### Cards of the same rank

They can be played together: with three 6s, the three can go during the same
turn. The last one sets the suit to follow. Eights work the same way, and the
suit is chosen after the last one.

After any card, you may press "Passer" to keep the others for later, as long as
you could still play. Without a playable card after an ace, a 2, a 10 or a
joker, you draw. The computer plays by the same rules.

### Several cards at once

An ace, a 2, a 10 or a joker lets you play again, so you can prepare the whole
turn. Tap the cards in the order you want: each one rises and shows its place.
Tap it again to take it out. "Jouer" then plays them one after the other.

## Levels

| Level | Cards | Strategy |
| --- | --- | --- |
| Novice | 3 | Plays any card that fits, most of the time |
| Débutant | 4 | Still makes mistakes |
| Intermédiaire | 5 | Gets rid of its jokers early |
| Avancé | 6 | Attacks with its 10s and 2s (the 2017 computer) |
| Professionnel | 7 | Attacks, and sees when it can finish in one turn |
| Maître | 7 | Imagines 60 possible hands for you and plays each to the end |
| Légende | 7 | Imagines 150, and remembers what you could not play |

No level sees your cards. `dart run tool/level_strength.dart` measures them
against the same opponent. Over 700 to 10,000 hands of 7 cards each against
"Avancé", the average result per hand was -32.5, -19.3, -5.7, +0.9, +2.5, +11.0
and +19.7 points, from Novice to Légende.

## Ranking points

The points won in a hand are multiplied by the level, from 1 for Novice to 7 for
Légende, and added to a total that only grows. It is meant for a leaderboard.

## Card packs

Chosen in the options: "Casino" (a public domain deck), "Grands signes" (big
signs, four colours, effects written on the cards) and "Original". Sources are
in `assets/images/CREDITS.md`. The typefaces are Lilita One and Nunito, both under
the SIL Open Font License.

## Languages

French by default, or English, chosen at the top of the options. All the texts
are in `lib/l10n`.

## Tables

Six looks, in the options: casino green, midnight blue, royal red, art deco
purple, raffia (after the woven cloths of the Kuba) and bare wood. They are drawn
by `lib/table3d/table_art.dart`.

## Backgrounds

Also in the options: a garden, the savanna, a beach, a city at night, mountains,
or a picture from the phone. The picture is only kept on the phone. The scenes
are drawn by `tool/scenes/make_scenes.py`.

## Sounds and music

The cards are real recordings, and each event has its own sound: dealing,
selecting, playing, drawing, an attack, a suit chosen, a refused move, a hand
or a game won or lost. The two pieces of music were composed for the game and
get quieter under a panel or a tune. Sources are in `assets/audio/CREDITS.md`.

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
- The computer follows the strategy of its level. In the Java version it always
  played like "Avancé".
- Several cards can be selected and played in one go.
- There are two more levels, and three card packs.
- Cards of the same rank can be played during one turn, and a turn can be ended
  with "Passer".
- All the screens were redrawn around the table: cloth, wood and gold. "Aide" is
  now a real page of rules, and the phone's back button pauses the game.
- The background can be changed, even for a picture of your own.
- The deck ripples when touched, and stays selected until its card leaves.
- New sounds and music.
- A drawn card that fits can be played at once.
- The look of the table can be changed.
- The game exists in French and English, with an "À propos" page.

## Google Play

- `flutter build appbundle --release --target-platform android-arm64` makes the
  file to send. It is signed with the upload key when `android/key.properties`
  and the keystore it names are there. They are never in this repository.
- `store/` holds the icon, the banner, the screenshots and the texts of the
  listing. `node tool/store/art.js` draws the icon and the banner, and
  `node tool/store/shots.js` takes the screenshots from a web build.
- The privacy policy is `PRIVACY.md`.
