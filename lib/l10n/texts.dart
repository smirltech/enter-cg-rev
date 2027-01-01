import 'package:flutter/foundation.dart';

import '../game/ai.dart';
import '../game/backdrop.dart';
import '../game/card_pack.dart';
import '../game/language.dart';
import '../game/playing_card.dart';
import '../game/table_look.dart';
import '../game/table_state.dart';

part 'texts_en.dart';
part 'texts_fr.dart';

/// The language shown. The app listens to it.
final language = ValueNotifier(Language.french);

/// Every text of the game, in the language shown.
Texts get tr => switch (language.value) {
  Language.french => const _French(),
  Language.english => const _English(),
};

/// A title and its paragraph.
typedef Topic = (String title, String text);

abstract class Texts {
  const Texts();

  // Names of what can be chosen
  String level(AiLevel level);
  String levelDetail(AiLevel level);
  String cardPack(CardPack pack);
  String tableLook(TableLook look);
  String backdrop(Backdrop backdrop);
  String suit(int suit);

  // Title
  String get play;
  String levelLine(AiLevel level);
  String runningScore(int mine, int theirs);
  String get scores;
  String get options;
  String get rulesShort;
  String get about;

  // Options
  String get levelTitle;
  String startingCards(int count);
  String get limitTitle;
  String points(int count);
  String get packTitle;
  String get tableTitle;
  String get backdropTitle;
  String get changePhoto;
  String get galleryFailed;
  String get photoFailed;
  String get sound;
  String get music;
  String get effects;
  String get less;
  String get more;
  String get eraseScores;
  String get eraseTitle;
  String get eraseText;
  String get erase;
  String get cancel;
  String get erased;

  // Scores
  String get ranking;
  String rankingText(int factor);
  String rankingGain(int points);
  String get finishedGames;
  String get noGame;
  String noGameText(int limit);
  String get won;
  String get success;
  String get lost;
  String percent(int value);
  String get bestResult;
  String get worstResult;
  String result(int mine, int theirs);
  String get gameWon;
  String get gameLost;
  String gameLine(GameResult result);

  // Table
  String get you;
  String get computer;
  String cards(int count);
  String get yourTurn;
  String get playOrKeep;
  String another(int rank);
  String playSelection(int count);
  String get pass;
  String get drawnCardOnly;
  String get sameRankOnly;
  String get cannotDraw;
  String get cannotPlay;
  String get cannotFollow;
  String get nextCards;
  String get previousCards;
  String get chooseSuit;

  // Panels
  String get wonGame;
  String get lostGame;
  String get wonHand;
  String get lostHand;
  String youWin(int points);
  String computerWins(int points);
  String get newGame;
  String get nextHand;
  String get menu;
  String get pause;
  String get resume;
  String get quitHand;
  String get quitHandText;
  String get back;

  // Rules
  String get rules;
  List<Topic> get basics;
  String get specialCards;

  /// Ace, two, ten, joker, eight.
  List<Topic> get specials;
  List<Topic> get details;

  // About
  String version(String number);
  String get aboutGame;
  String get developer;
  String get sourceCode;
  String get thanks;
  List<Topic> get credits;
  String get privacy;
  String get privacyText;
  String get licences;
}
