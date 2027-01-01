import 'package:material_ui/material_ui.dart';

import '../game/playing_card.dart';
import '../l10n/texts.dart';
import '../table3d/menu_scene.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  /// In the order of [Texts.specials].
  static const _special = [
    PlayingCard(Suit.spade, 1),
    PlayingCard(Suit.heart, 2),
    PlayingCard(Suit.club, 10),
    PlayingCard(Suit.joker, Rank.jokerColor),
    PlayingCard(Suit.diamond, 8),
  ];

  @override
  Widget build(BuildContext context) => ClothScreen(
    title: tr.rules,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        for (final (title, text) in tr.basics) _Topic(title, text),
        Text(tr.specialCards, style: Fonts.display(22)),
        const SizedBox(height: 10),
        Well(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              for (final (i, (name, effect)) in tr.specials.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    spacing: 16,
                    children: [
                      CardFace(_special[i], width: 56),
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
        for (final (title, text) in tr.details) _Topic(title, text),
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
