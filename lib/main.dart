import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/backdrop.dart';
import 'game/language.dart';
import 'l10n/texts.dart';
import 'screens/title_screen.dart';
import 'services/game_audio.dart';
import 'services/photo_store.dart';
import 'services/session.dart';
import 'services/table_store.dart';
import 'table3d/card_art.dart';
import 'table3d/table_art.dart';
import 'widgets/game_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final font in ['LilitaOne', 'Nunito']) {
      yield LicenseEntryWithLineBreaks([
        font,
      ], await rootBundle.loadString('assets/fonts/${font}_OFL.txt'));
    }
  });
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  final store = TableStore();
  final audio = DeviceAudio();
  final table = await store.load();
  language.value = table.language;
  final photos = PhotoStore();
  await CardArt.load(table.cardPack);
  final shown = await CardArt.useBackdrop(
    table.backdrop,
    photo: table.backdrop == Backdrop.photo ? await photos.load() : null,
  );
  if (!shown) {
    table.backdrop = Backdrop.garden;
    await CardArt.useBackdrop(table.backdrop);
  }
  TableArt.look = table.look;
  runApp(
    EnterCgApp(
      session: Session(
        table: table,
        store: store,
        audio: audio,
        photos: photos,
      ),
    ),
  );
  await audio.init();
}

class EnterCgApp extends StatefulWidget {
  const EnterCgApp({super.key, required this.session});

  final Session session;

  @override
  State<EnterCgApp> createState() => _EnterCgAppState();
}

class _EnterCgAppState extends State<EnterCgApp> {
  late final AppLifecycleListener _lifecycle;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    uiClick = () => widget.session.audio.play(Sound.tap);
    _lifecycle = AppLifecycleListener(
      onHide: widget.session.audio.suspend,
      onShow: widget.session.audio.resume,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: language,
    builder: (_, shown, _) => _app(shown),
  );

  Widget _app(Language shown) => MaterialApp(
    locale: Locale(shown.code),
    supportedLocales: [for (final l in Language.values) Locale(l.code)],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    title: 'Enter CG',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Nunito',
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14704A)),
    ),
    builder: (context, child) => Listener(
      onPointerUp: (_) {
        if (_touched) return;
        _touched = true;
        widget.session.audio.onFirstTouch();
      },
      child: _PortraitFrame(child: child!),
    ),
    home: TitleScreen(session: widget.session),
  );
}

/// The game is drawn for an upright phone: on tablets and in a browser it
/// stays in a centred column.
class _PortraitFrame extends StatelessWidget {
  const _PortraitFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF07331F),
    child: LayoutBuilder(
      builder: (context, box) => Center(
        child: SizedBox(
          width: min(box.maxWidth, box.maxHeight * 0.64),
          height: box.maxHeight,
          child: ClipRect(child: child),
        ),
      ),
    ),
  );
}
