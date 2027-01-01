import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/title_screen.dart';
import 'services/game_audio.dart';
import 'services/session.dart';
import 'services/table_store.dart';
import 'table3d/card_art.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Roboto',
    ], await rootBundle.loadString('assets/fonts/Roboto_LICENSE.txt'));
  });
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  final store = TableStore();
  final audio = DeviceAudio();
  final table = await store.load();
  await CardArt.load(table.cardPack);
  runApp(
    EnterCgApp(
      session: Session(table: table, store: store, audio: audio),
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
  Widget build(BuildContext context) => MaterialApp(
    title: 'Enter CG',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Roboto',
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF33B5E5)),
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
    color: const Color(0xFF2B2B2B),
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
