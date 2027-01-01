part of 'texts.dart';

class _French extends Texts {
  const _French();

  @override
  String level(AiLevel level) => switch (level) {
    AiLevel.rookie => 'Novice',
    AiLevel.beginner => 'Débutant',
    AiLevel.intermediate => 'Intermédiaire',
    AiLevel.advanced => 'Avancé',
    AiLevel.professional => 'Professionnel',
    AiLevel.master => 'Maître',
    AiLevel.legend => 'Légende',
  };
  @override
  String levelDetail(AiLevel level) => switch (level) {
    AiLevel.rookie => 'Joue le plus souvent au hasard.',
    AiLevel.beginner => 'Se trompe encore de temps en temps.',
    AiLevel.intermediate => 'Se débarrasse vite de ses jokers.',
    AiLevel.advanced => 'Attaque dès que possible avec ses 10 et ses 2.',
    AiLevel.professional => 'Attaque, et voit quand il peut finir en un tour.',
    AiLevel.master => 'Imagine la suite de la manche avant de jouer.',
    AiLevel.legend => 'Retient aussi les cartes qui vous manquent.',
  };
  @override
  String cardPack(CardPack pack) => switch (pack) {
    CardPack.casino => 'Casino',
    CardPack.large => 'Grands signes',
    CardPack.original => 'Original',
  };
  @override
  String tableLook(TableLook look) => switch (look) {
    TableLook.green => 'Casino',
    TableLook.blue => 'Nuit bleue',
    TableLook.red => 'Royale',
    TableLook.purple => 'Art déco',
    TableLook.raffia => 'Raphia',
    TableLook.planks => 'Bois',
  };
  @override
  String backdrop(Backdrop backdrop) => switch (backdrop) {
    Backdrop.garden => 'Jardin',
    Backdrop.savanna => 'Savane',
    Backdrop.beach => 'Plage',
    Backdrop.night => 'Ville la nuit',
    Backdrop.mountains => 'Montagnes',
    Backdrop.photo => 'Ma photo',
  };
  @override
  String suit(int suit) => switch (suit) {
    Suit.heart => 'Cœur',
    Suit.diamond => 'Carreau',
    Suit.club => 'Trèfle',
    _ => 'Pique',
  };

  @override
  String get play => 'Jouer';
  @override
  String levelLine(AiLevel level) => 'Niveau ${this.level(level)}';
  @override
  String runningScore(int mine, int theirs) => 'Vous $mine, Ordi $theirs';
  @override
  String get scores => 'Scores';
  @override
  String get options => 'Options';
  @override
  String get rulesShort => 'Règles';
  @override
  String get about => 'À propos';

  @override
  String get levelTitle => 'Niveau';
  @override
  String startingCards(int count) => '$count cartes au départ.';
  @override
  String get limitTitle => 'Score à atteindre';
  @override
  String points(int count) => '$count points';
  @override
  String get packTitle => 'Jeu de cartes';
  @override
  String get tableTitle => 'Table';
  @override
  String get backdropTitle => 'Arrière-plan';
  @override
  String get changePhoto => 'Changer';
  @override
  String get galleryFailed => "La galerie ne s'ouvre pas.";
  @override
  String get photoFailed => 'Cette image ne peut pas être affichée.';
  @override
  String get sound => 'Son';
  @override
  String get music => 'Musique';
  @override
  String get effects => 'Effets';
  @override
  String get less => 'Moins';
  @override
  String get more => 'Plus';
  @override
  String get eraseScores => 'Effacer les scores';
  @override
  String get eraseTitle => 'Tout effacer ?';
  @override
  String get eraseText =>
      'Vos scores et vos parties terminées seront effacés. Le niveau et le '
      'score à atteindre reprendront leur valeur de départ. Vos points de '
      'classement sont gardés.';
  @override
  String get erase => 'Effacer';
  @override
  String get cancel => 'Annuler';
  @override
  String get erased => 'Scores effacés';

  @override
  String get ranking => 'Points de classement';
  @override
  String rankingText(int factor) =>
      'À votre niveau, vos points gagnés comptent × $factor.';
  @override
  String rankingGain(int points) => 'Classement : +$points';
  @override
  String get finishedGames => 'Parties terminées';
  @override
  String get noGame => 'Aucune partie terminée';
  @override
  String noGameText(int limit) =>
      'Jouez jusqu’à ce qu’un joueur atteigne $limit points. Le résultat '
      'apparaîtra ici.';
  @override
  String get won => 'Gagnées';
  @override
  String get success => 'Réussite';
  @override
  String get lost => 'Perdues';
  @override
  String percent(int value) => '$value %';
  @override
  String get bestResult => 'Meilleur résultat';
  @override
  String get worstResult => 'Moins bon résultat';
  @override
  String result(int mine, int theirs) => '$mine à $theirs';
  @override
  String get gameWon => 'Gagnée';
  @override
  String get gameLost => 'Perdue';
  @override
  String gameLine(GameResult result) {
    final share = result.percent;
    return 'Partie ${result.id}, écart ${result.diff}'
        '${share == null ? '' : ' (${percent(share)})'}';
  }

  @override
  String get you => 'Vous';
  @override
  String get computer => 'Ordi';
  @override
  String cards(int count) => count == 1 ? '1 carte' : '$count cartes';
  @override
  String get yourTurn => 'À vous de jouer';
  @override
  String get playOrKeep => 'Jouez-la ou passez';
  @override
  String another(int rank) => switch (rank) {
    11 => 'Encore un valet ?',
    12 => 'Encore une dame ?',
    13 => 'Encore un roi ?',
    _ => 'Encore un $rank ?',
  };
  @override
  String playSelection(int count) => count == 1 ? 'Jouer' : 'Jouer ($count)';
  @override
  String get pass => 'Passer';
  @override
  String get drawnCardOnly => 'Jouez la carte piochée, ou passez.';
  @override
  String get sameRankOnly => 'Ajoutez une carte de même valeur, ou passez.';
  @override
  String get cannotDraw => 'Vous pouvez jouer une carte de votre main.';
  @override
  String get cannotPlay => 'Cette carte ne peut pas être jouée.';
  @override
  String get cannotFollow => 'Cette carte ne peut pas suivre.';
  @override
  String get nextCards => 'Cartes suivantes';
  @override
  String get previousCards => 'Cartes précédentes';
  @override
  String get chooseSuit => 'Choisissez la couleur';

  @override
  String get wonGame => 'Partie gagnée !';
  @override
  String get lostGame => 'Partie perdue';
  @override
  String get wonHand => 'Manche gagnée !';
  @override
  String get lostHand => 'Manche perdue';
  @override
  String youWin(int points) => 'Vous gagnez $points points';
  @override
  String computerWins(int points) => "L'ordi gagne $points points";
  @override
  String get newGame => 'Nouvelle partie';
  @override
  String get nextHand => 'Manche suivante';
  @override
  String get menu => 'Menu';
  @override
  String get pause => 'Pause';
  @override
  String get resume => 'Reprendre';
  @override
  String get quitHand => 'Quitter la manche';
  @override
  String get quitHandText =>
      'Vos points sont gardés, mais cette manche sera redistribuée.';
  @override
  String get back => 'Retour';

  @override
  String get rules => 'Règles du jeu';
  @override
  List<Topic> get basics => const [
    (
      'Le but',
      "Videz votre main avant l'ordinateur. Vous gagnez alors les points des "
          'cartes qui lui restent. Le premier à atteindre le score choisi '
          'gagne la partie.',
    ),
    (
      'À votre tour',
      'Glissez une carte sur la pile. Elle doit avoir la même couleur ou la '
          'même valeur que celle du dessus. Si vous ne pouvez rien poser, '
          'touchez la pioche : vous prenez une carte. Si elle convient, elle '
          'se lève : touchez «\u00a0Jouer\u00a0» pour la poser, ou «\u00a0Passer\u00a0» pour la '
          'garder. Sinon, votre tour se termine.',
    ),
  ];
  @override
  String get specialCards => 'Les cartes spéciales';
  @override
  List<Topic> get specials => const [
    ('As', 'Vous rejouez tout de suite.'),
    ('Deux', "L'autre joueur pioche 2 cartes et vous rejouez."),
    ('Dix', "L'autre joueur pioche 4 cartes et vous rejouez."),
    (
      'Joker',
      "Se pose sur tout. L'autre joueur pioche 5 cartes et vous rejouez la "
          'carte que vous voulez.',
    ),
    ('Huit', 'Se pose sur tout. Vous choisissez la couleur à suivre.'),
  ];
  @override
  List<Topic> get details => const [
    (
      'Les cartes de même valeur',
      'Elles se jouent ensemble : avec trois 6, vous pouvez poser les trois '
          'pendant le même tour. La dernière posée donne la couleur à suivre.',
    ),
    (
      'Passer',
      'Après avoir posé une carte, rien ne vous oblige à continuer. Touchez '
          '«\u00a0Passer\u00a0» pour garder les autres cartes et laisser la main.',
    ),
    (
      'Préparer son tour',
      "Touchez vos cartes dans l'ordre voulu. Chacune se lève et montre son "
          'numéro. Touchez «\u00a0Jouer\u00a0» pour les poser.',
    ),
    (
      'Les points',
      'Un joker vaut 50 points, un huit 25, un valet, une dame ou un roi 10. '
          'Les autres cartes valent leur chiffre.',
    ),
    (
      'Le classement',
      'Les points que vous gagnez sont multipliés par le niveau : 1 pour '
          'Novice, 2 pour Débutant, et ainsi de suite jusqu’à 7 pour Légende.',
    ),
  ];

  @override
  String version(String number) => 'Version $number';
  @override
  String get aboutGame =>
      'Un jeu de cartes inspiré du huit américain, seul contre '
      "l'ordinateur. Né sur Android en 2017, il a été entièrement refait en "
      '3D.';
  @override
  String get developer => 'Développeur';
  @override
  String get sourceCode => 'Code source';
  @override
  String get thanks => 'Remerciements';
  @override
  List<Topic> get credits => const [
    ('Cartes Casino', 'Austin Gabriel, domaine public (CC0)'),
    ('Bruits de cartes', 'Kenney, domaine public (CC0)'),
    ('Instruments', 'FluidR3 GM, Frank Wen'),
    ('Lettres', 'Lilita One et Nunito, licence OFL'),
    ('Moteur de jeu', 'Flutter et Flame'),
  ];
  @override
  String get privacy => 'Vie privée';
  @override
  String get privacyText =>
      'Le jeu fonctionne sans Internet et ne recueille aucune donnée. Vos '
      'scores, vos réglages et votre photo sont gardés sur votre téléphone. Android '
      'peut en mettre une copie dans la sauvegarde de votre compte Google.\n'
      'Texte complet : github.com/smirltech/enter-cg-rev, fichier PRIVACY.md.';
  @override
  String get licences => 'Licences';
}
