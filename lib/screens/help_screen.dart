import 'package:material_ui/material_ui.dart';

import '../game/playing_card.dart';
import '../table3d/menu_scene.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _special = [
    (PlayingCard(Suit.spade, 1), 'As', 'Vous rejouez tout de suite.'),
    (
      PlayingCard(Suit.heart, 2),
      'Deux',
      "L'autre joueur pioche 2 cartes et vous rejouez.",
    ),
    (
      PlayingCard(Suit.club, 10),
      'Dix',
      "L'autre joueur pioche 4 cartes et vous rejouez.",
    ),
    (
      PlayingCard(Suit.joker, Rank.jokerColor),
      'Joker',
      "Se pose sur tout. L'autre joueur pioche 5 cartes et vous rejouez la "
          'carte que vous voulez.',
    ),
    (
      PlayingCard(Suit.diamond, 8),
      'Huit',
      'Se pose sur tout. Vous choisissez la couleur à suivre.',
    ),
  ];

  @override
  Widget build(BuildContext context) => ClothScreen(
    title: 'Règles du jeu',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        const _Topic(
          'Le but',
          "Videz votre main avant l'ordinateur. Vous gagnez alors les points "
              "des cartes qui lui restent. Le premier à atteindre le score "
              'choisi gagne la partie.',
        ),
        const _Topic(
          'À votre tour',
          'Glissez une carte sur la pile. Elle doit avoir la même couleur ou '
              'la même valeur que celle du dessus. Si vous ne pouvez rien '
              'poser, touchez la pioche : vous prenez une carte. Si elle '
              'convient, elle se lève : touchez « Jouer » pour la poser, ou '
              '« Passer » pour la garder. Sinon, votre tour se termine.',
        ),
        Text('Les cartes spéciales', style: Fonts.display(22)),
        const SizedBox(height: 10),
        Well(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              for (final (card, name, effect) in _special)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    spacing: 16,
                    children: [
                      CardFace(card, width: 56),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: Fonts.display(20, color: Palette.gold),
                            ),
                            Text(effect, style: Fonts.body(16)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const _Topic(
          'Les cartes de même valeur',
          'Elles se jouent ensemble : avec trois 6, vous pouvez poser les '
              'trois pendant le même tour. La dernière posée donne la couleur '
              'à suivre.',
        ),
        const _Topic(
          'Passer',
          "Après avoir posé une carte, rien ne vous oblige à continuer. "
              'Touchez « Passer » pour garder les autres cartes et laisser la '
              'main.',
        ),
        const _Topic(
          'Préparer son tour',
          "Touchez vos cartes dans l'ordre voulu. Chacune se lève et montre "
              'son numéro. Touchez « Jouer » pour les poser.',
        ),
        const _Topic(
          'Les points',
          'Un joker vaut 50 points, un huit 25, un valet, une dame ou un roi '
              '10. Les autres cartes valent leur chiffre.',
        ),
      ],
    ),
  );
}

class _Topic extends StatelessWidget {
  const _Topic(this.title, this.text);

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(title, style: Fonts.display(22)),
        Text(text, style: Fonts.body(16)),
      ],
    ),
  );
}
