import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';
import 'title_screen.dart';

/// The same as in `pubspec.yaml`, which a test checks.
const appVersion = '4.6.0';

/// The game, who made it, and what it owes to others.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => ClothScreen(
    title: tr.about,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 32),
      children: [
        const SizedBox(height: 110, child: FittedBox(child: GameLogo())),
        const SizedBox(height: 6),
        Text(
          tr.version(appVersion),
          textAlign: TextAlign.center,
          style: Fonts.body(16, color: Palette.cardDim),
        ),
        const SizedBox(height: 14),
        Text(tr.aboutGame, textAlign: TextAlign.center, style: Fonts.body(16)),
        const SizedBox(height: 22),
        Well(
          child: Row(
            spacing: 14,
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: Palette.gold,
                child: Icon(Icons.person_rounded, size: 34, color: Palette.ink),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.developer,
                      style: Fonts.body(15, color: Palette.cardDim),
                    ),
                    Text('Francis Nduba Numbi', style: Fonts.display(22)),
                    Text('© 2017–2027', style: Fonts.body(14)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _title(tr.thanks),
        Well(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (final (what, who) in tr.credits) _line(what, who),
              _line(tr.sourceCode, 'github.com/smirltech/enter-cg-rev'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _title(tr.privacy),
        Text(tr.privacyText, style: Fonts.body(16)),
        const SizedBox(height: 22),
        GameButton(
          look: ButtonLook.wood,
          onPressed: () => showLicensePage(
            context: context,
            applicationName: 'Enter CG',
            applicationVersion: appVersion,
          ),
          child: Text(tr.licences),
        ),
      ],
    ),
  );

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: Fonts.display(22)),
  );

  Widget _line(String what, String who) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(what, style: Fonts.display(17, color: Palette.gold)),
      Text(who, style: Fonts.body(15)),
    ],
  );
}
