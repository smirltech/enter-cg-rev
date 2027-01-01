part of 'texts.dart';

class _English extends Texts {
  const _English();

  @override
  String level(AiLevel level) => switch (level) {
    AiLevel.rookie => 'Novice',
    AiLevel.beginner => 'Beginner',
    AiLevel.intermediate => 'Intermediate',
    AiLevel.advanced => 'Advanced',
    AiLevel.professional => 'Professional',
    AiLevel.master => 'Master',
    AiLevel.legend => 'Legend',
  };
  @override
  String levelDetail(AiLevel level) => switch (level) {
    AiLevel.rookie => 'Mostly plays at random.',
    AiLevel.beginner => 'Still makes a mistake now and then.',
    AiLevel.intermediate => 'Gets rid of its jokers quickly.',
    AiLevel.advanced => 'Attacks with its 10s and 2s as soon as it can.',
    AiLevel.professional => 'Attacks, and sees when it can finish in one turn.',
    AiLevel.master => 'Imagines the rest of the hand before playing.',
    AiLevel.legend => 'Also remembers the cards you are missing.',
  };
  @override
  String cardPack(CardPack pack) => switch (pack) {
    CardPack.casino => 'Casino',
    CardPack.large => 'Big symbols',
    CardPack.original => 'Original',
  };
  @override
  String tableLook(TableLook look) => switch (look) {
    TableLook.green => 'Casino',
    TableLook.blue => 'Midnight',
    TableLook.red => 'Royal',
    TableLook.purple => 'Art deco',
    TableLook.raffia => 'Raffia',
    TableLook.planks => 'Wood',
  };
  @override
  String backdrop(Backdrop backdrop) => switch (backdrop) {
    Backdrop.garden => 'Garden',
    Backdrop.savanna => 'Savanna',
    Backdrop.beach => 'Beach',
    Backdrop.night => 'City at night',
    Backdrop.mountains => 'Mountains',
    Backdrop.photo => 'My photo',
  };
  @override
  String suit(int suit) => switch (suit) {
    Suit.heart => 'Hearts',
    Suit.diamond => 'Diamonds',
    Suit.club => 'Clubs',
    _ => 'Spades',
  };

  @override
  String get play => 'Play';
  @override
  String levelLine(AiLevel level) => '${this.level(level)} level';
  @override
  String runningScore(int mine, int theirs) => 'You $mine, CPU $theirs';
  @override
  String get scores => 'Scores';
  @override
  String get options => 'Options';
  @override
  String get rulesShort => 'Rules';
  @override
  String get about => 'About';

  @override
  String get levelTitle => 'Level';
  @override
  String startingCards(int count) => '$count cards to start with.';
  @override
  String get limitTitle => 'Score to reach';
  @override
  String points(int count) => '$count points';
  @override
  String get packTitle => 'Cards';
  @override
  String get tableTitle => 'Table';
  @override
  String get backdropTitle => 'Background';
  @override
  String get changePhoto => 'Change';
  @override
  String get galleryFailed => 'The gallery does not open.';
  @override
  String get photoFailed => 'This picture cannot be shown.';
  @override
  String get sound => 'Sound';
  @override
  String get music => 'Music';
  @override
  String get effects => 'Effects';
  @override
  String get less => 'Less';
  @override
  String get more => 'More';
  @override
  String get eraseScores => 'Erase the scores';
  @override
  String get eraseTitle => 'Erase everything?';
  @override
  String get eraseText =>
      'Your scores and finished games will be erased. The level and the score '
      'to reach will go back to their starting values. Your ranking points are '
      'kept.';
  @override
  String get erase => 'Erase';
  @override
  String get cancel => 'Cancel';
  @override
  String get erased => 'Scores erased';

  @override
  String get ranking => 'Ranking points';
  @override
  String rankingText(int factor) =>
      'At your level, the points you win count × $factor.';
  @override
  String rankingGain(int points) => 'Ranking: +$points';
  @override
  String get finishedGames => 'Finished games';
  @override
  String get noGame => 'No finished game yet';
  @override
  String noGameText(int limit) =>
      'Play until someone reaches $limit points. The result will appear here.';
  @override
  String get won => 'Won';
  @override
  String get success => 'Win rate';
  @override
  String get lost => 'Lost';
  @override
  String percent(int value) => '$value%';
  @override
  String get bestResult => 'Best result';
  @override
  String get worstResult => 'Worst result';
  @override
  String result(int mine, int theirs) => '$mine to $theirs';
  @override
  String get gameWon => 'Won';
  @override
  String get gameLost => 'Lost';
  @override
  String gameLine(GameResult result) {
    final share = result.percent;
    return 'Game ${result.id}, margin ${result.diff}'
        '${share == null ? '' : ' (${percent(share)})'}';
  }

  @override
  String get you => 'You';
  @override
  String get computer => 'CPU';
  @override
  String cards(int count) => count == 1 ? '1 card' : '$count cards';
  @override
  String get yourTurn => 'Your turn';
  @override
  String get playOrKeep => 'Play it or pass';
  @override
  String another(int rank) => switch (rank) {
    11 => 'Another jack?',
    12 => 'Another queen?',
    13 => 'Another king?',
    _ => 'Another $rank?',
  };
  @override
  String playSelection(int count) => count == 1 ? 'Play' : 'Play ($count)';
  @override
  String get pass => 'Pass';
  @override
  String get drawnCardOnly => 'Play the card you drew, or pass.';
  @override
  String get sameRankOnly => 'Add a card of the same rank, or pass.';
  @override
  String get cannotDraw => 'You can play a card from your hand.';
  @override
  String get cannotPlay => 'This card cannot be played.';
  @override
  String get cannotFollow => 'This card cannot follow.';
  @override
  String get nextCards => 'Next cards';
  @override
  String get previousCards => 'Previous cards';
  @override
  String get chooseSuit => 'Choose the suit';

  @override
  String get wonGame => 'You win the game!';
  @override
  String get lostGame => 'You lose the game';
  @override
  String get wonHand => 'You win the hand!';
  @override
  String get lostHand => 'You lose the hand';
  @override
  String youWin(int points) => 'You score $points points';
  @override
  String computerWins(int points) => 'The CPU scores $points points';
  @override
  String get newGame => 'New game';
  @override
  String get nextHand => 'Next hand';
  @override
  String get menu => 'Menu';
  @override
  String get pause => 'Paused';
  @override
  String get resume => 'Resume';
  @override
  String get quitHand => 'Leave the hand';
  @override
  String get quitHandText =>
      'Your points are kept, but this hand will be dealt again.';
  @override
  String get back => 'Back';

  @override
  String get rules => 'How to play';
  @override
  List<Topic> get basics => const [
    (
      'The goal',
      'Empty your hand before the computer does. You then score the points of '
          'the cards it still holds. The first to reach the chosen score wins '
          'the game.',
    ),
    (
      'On your turn',
      'Drag a card onto the pile. It must have the same suit or the same rank '
          'as the top card. If you cannot play anything, tap the deck to draw '
          'a card. If it fits, it rises: tap “Play” to play it, or “Pass” to '
          'keep it. Otherwise your turn ends.',
    ),
  ];
  @override
  String get specialCards => 'Special cards';
  @override
  List<Topic> get specials => const [
    ('Ace', 'You play again right away.'),
    ('Two', 'The other player draws 2 cards and you play again.'),
    ('Ten', 'The other player draws 4 cards and you play again.'),
    (
      'Joker',
      'Goes on anything. The other player draws 5 cards, then you play any '
          'card you like.',
    ),
    ('Eight', 'Goes on anything. You choose the suit to follow.'),
  ];
  @override
  List<Topic> get details => const [
    (
      'Cards of the same rank',
      'They can be played together: with three 6s, you can play all three in '
          'the same turn. The last one sets the suit to follow.',
    ),
    (
      'Passing',
      'After playing a card, you do not have to go on. Tap “Pass” to keep '
          'your other cards and end your turn.',
    ),
    (
      'Planning your turn',
      'Tap your cards in the order you want. Each one rises and shows its '
          'number. Tap “Play” to play them.',
    ),
    (
      'Points',
      'A joker is worth 50 points, an eight 25, and a jack, queen or king 10. '
          'The other cards are worth their number.',
    ),
    (
      'The ranking',
      'The points you win are multiplied by the level: 1 for Novice, 2 for '
          'Beginner, and so on up to 7 for Legend.',
    ),
  ];

  @override
  String version(String number) => 'Version $number';
  @override
  String get aboutGame =>
      'A card game inspired by Crazy Eights, one player against the computer. '
      'Born on Android in 2017, it was entirely remade in 3D.';
  @override
  String get developer => 'Developer';
  @override
  String get sourceCode => 'Source code';
  @override
  String get thanks => 'Credits';
  @override
  List<Topic> get credits => const [
    ('Casino cards', 'Austin Gabriel, public domain (CC0)'),
    ('Card sounds', 'Kenney, public domain (CC0)'),
    ('Instruments', 'FluidR3 GM, Frank Wen'),
    ('Typefaces', 'Lilita One and Nunito, OFL licence'),
    ('Game engine', 'Flutter and Flame'),
  ];
  @override
  String get privacy => 'Privacy';
  @override
  String get privacyText =>
      'The game works without the Internet and collects no data. Your scores, '
      'settings and photo are kept on your phone. Android may put a copy in the '
      'backup of your Google account.\n'
      'Full text: github.com/smirltech/enter-cg-rev, file PRIVACY.md.';
  @override
  String get licences => 'Licences';
}
