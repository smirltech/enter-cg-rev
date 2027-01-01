import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../game/ai.dart';
import '../game/backdrop.dart';
import '../game/card_pack.dart';
import '../game/language.dart';
import '../game/table_look.dart';
import '../game/table_state.dart';
import '../l10n/texts.dart';
import '../services/game_audio.dart';
import '../services/session.dart';
import '../table3d/card_art.dart';
import '../table3d/table_art.dart';
import '../widgets/game_ui.dart';
import '../widgets/palette.dart';
import '../widgets/toast.dart';

class OptionsScreen extends StatefulWidget {
  const OptionsScreen({super.key, required this.session});

  final Session session;

  @override
  State<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends State<OptionsScreen> {
  Session get session => widget.session;
  TableState get table => session.table;

  @override
  void initState() {
    super.initState();
    session.audio.playMusic(Music.menu);
    _loadPhoto();
  }

  /// The player's own background, if they chose one before.
  Uint8List? _photo;

  Future<void> _loadPhoto() async {
    final photo = await session.photos.load();
    if (mounted && photo != null) setState(() => _photo = photo);
  }

  Future<void> _useBackdrop(Backdrop chosen) async {
    uiClick?.call();
    var photo = _photo;
    // A second touch on "Ma photo" changes the picture.
    if (chosen == Backdrop.photo &&
        (photo == null || table.backdrop == Backdrop.photo)) {
      try {
        photo = await session.photos.pick();
      } catch (e) {
        debugPrint('Gallery: $e');
        if (mounted) showToast(context, tr.galleryFailed);
        return;
      }
      if (photo == null) return;
    }
    if (!await CardArt.useBackdrop(chosen, photo: photo)) {
      if (mounted) showToast(context, tr.photoFailed);
      return;
    }
    if (chosen == Backdrop.photo && photo != _photo) {
      await session.photos.save(photo!);
    }
    table.backdrop = chosen;
    session.save();
    if (mounted) setState(() => _photo = photo);
  }

  void _set(VoidCallback change) {
    setState(change);
    session.save();
  }

  void _useLanguage(Language chosen) {
    language.value = chosen;
    _set(() => table.language = chosen);
    CardArt.use(table.cardPack);
  }

  Future<void> _reset() async {
    final sure = await showGeneralDialog<bool>(
      context: context,
      pageBuilder: (context, _, _) => GameDialog(
        title: tr.eraseTitle,
        children: [
          Text(
            tr.eraseText,
            textAlign: TextAlign.center,
            style: Fonts.body(16),
          ),
          const SizedBox(height: 18),
          GameButton(
            look: ButtonLook.red,
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr.erase),
          ),
          const SizedBox(height: 10),
          GameButton(
            look: ButtonLook.wood,
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr.cancel),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    _set(table.reset);
    showToast(context, tr.erased);
  }

  @override
  Widget build(BuildContext context) => ClothScreen(
    title: tr.options,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        // In both languages, to be found by someone lost in the other one.
        _section(
          'Langue / Language',
          Row(
            spacing: 8,
            children: [
              for (final l in Language.values)
                Expanded(
                  child: GameButton(
                    key: ValueKey(l),
                    look: table.language == l
                        ? ButtonLook.gold
                        : ButtonLook.wood,
                    onPressed: () => _useLanguage(l),
                    child: Text(l.label),
                  ),
                ),
            ],
          ),
          well: false,
        ),
        _section(tr.levelTitle, _level()),
        _section(
          tr.limitTitle,
          _Stepper(
            name: 'maxScore',
            index: TableState.maxScoreChoices.indexOf(table.maxScore),
            count: TableState.maxScoreChoices.length,
            onChanged: (i) =>
                _set(() => table.maxScore = TableState.maxScoreChoices[i]),
            child: Text(tr.points(table.maxScore), style: Fonts.display(24)),
          ),
        ),
        _section(
          tr.packTitle,
          Row(
            spacing: 8,
            children: [
              for (final pack in CardPack.values)
                Expanded(child: _packChoice(pack)),
            ],
          ),
          well: false,
        ),
        _section(
          tr.tableTitle,
          Column(
            spacing: 8,
            children: [
              for (var i = 0; i < TableLook.values.length; i += 3)
                Row(
                  spacing: 8,
                  children: [
                    for (final look in TableLook.values.skip(i).take(3))
                      Expanded(child: _tableChoice(look)),
                  ],
                ),
            ],
          ),
          well: false,
        ),
        _section(
          tr.backdropTitle,
          Column(
            spacing: 8,
            children: [
              for (var i = 0; i < Backdrop.values.length; i += 3)
                Row(
                  spacing: 8,
                  children: [
                    for (final b in Backdrop.values.skip(i).take(3))
                      Expanded(child: _backdropChoice(b)),
                  ],
                ),
            ],
          ),
          well: false,
        ),
        _section(
          tr.sound,
          Column(
            children: [
              _volume(Icons.music_note_rounded, tr.music, table.musicVolume, (
                v,
              ) {
                setState(() => table.musicVolume = v);
                session.audio.setMusicVolume(v);
              }),
              _volume(Icons.volume_up_rounded, tr.effects, table.clickVolume, (
                v,
              ) {
                setState(() => table.clickVolume = v);
                session.audio.setSoundVolume(v);
              }, onEnd: () => session.audio.play(Sound.place)),
            ],
          ),
        ),
        GameButton(
          look: ButtonLook.red,
          onPressed: _reset,
          child: Text(tr.eraseScores),
        ),
      ],
    ),
  );

  Widget _section(String title, Widget child, {bool well = true}) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(title, style: Fonts.display(22)),
        if (well) Well(child: child) else child,
      ],
    ),
  );

  Widget _level() => Column(
    children: [
      _Stepper(
        name: 'level',
        index: table.level.index,
        count: AiLevel.values.length,
        onChanged: (i) => _set(() => table.level = AiLevel.values[i]),
        child: Text(
          tr.level(table.level),
          style: Fonts.display(28, color: Palette.gold),
        ),
      ),
      const SizedBox(height: 12),
      // Steps that rise with the difficulty.
      SizedBox(
        height: 44,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final level in AiLevel.values)
              Expanded(
                child: Semantics(
                  button: true,
                  label: tr.level(level),
                  selected: level == table.level,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      uiClick?.call();
                      _set(() => table.level = level);
                    },
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 12 + level.index * 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: level.index <= table.level.index
                              ? Palette.gold
                              : Palette.cloth,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        '${tr.levelDetail(table.level)}\n'
        '${tr.startingCards(table.level.startingHand)}',
        textAlign: TextAlign.center,
        style: Fonts.body(16),
      ),
    ],
  );

  Widget _packChoice(CardPack pack) => _Choice(
    key: ValueKey(pack),
    label: tr.cardPack(pack),
    chosen: table.cardPack == pack,
    onTap: () {
      uiClick?.call();
      _set(() => table.cardPack = pack);
      CardArt.use(pack);
    },
    child: Padding(
      padding: const EdgeInsets.all(3),
      child: Image.asset(pack.preview, fit: BoxFit.contain),
    ),
  );

  Widget _tableChoice(TableLook look) => _Choice(
    key: ValueKey(look),
    label: tr.tableLook(look),
    chosen: table.look == look,
    onTap: () {
      uiClick?.call();
      TableArt.look = look;
      _set(() => table.look = look);
    },
    child: ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: RepaintBoundary(
        child: CustomPaint(painter: _TableCorner(look), size: Size.infinite),
      ),
    ),
  );

  Widget _backdropChoice(Backdrop backdrop) {
    final chosen = table.backdrop == backdrop;
    final photo = _photo;
    return _Choice(
      key: ValueKey(backdrop),
      label: backdrop == Backdrop.photo && chosen
          ? tr.changePhoto
          : tr.backdrop(backdrop),
      chosen: chosen,
      onTap: () => _useBackdrop(backdrop),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: SizedBox.expand(
          child: switch (backdrop) {
            Backdrop.photo when photo == null => const ColoredBox(
              color: Palette.cloth,
              child: Icon(
                Icons.add_photo_alternate_rounded,
                color: Palette.gold,
                size: 38,
              ),
            ),
            Backdrop.photo => Image.memory(
              photo!,
              fit: BoxFit.cover,
              cacheWidth: 360,
              errorBuilder: (_, _, _) => const Icon(Icons.broken_image_rounded),
            ),
            _ => Image.asset(
              backdrop.asset,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.5),
              cacheWidth: 360,
            ),
          },
        ),
      ),
    );
  }

  Widget _volume(
    IconData icon,
    String label,
    double value,
    ValueChanged<double> onChanged, {
    VoidCallback? onEnd,
  }) => Row(
    children: [
      Icon(icon, color: Palette.gold, size: 26),
      const SizedBox(width: 8),
      SizedBox(
        width: 74,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(label, style: Fonts.body(16, strong: true)),
        ),
      ),
      Expanded(
        child: SliderTheme(
          data: const SliderThemeData(
            trackHeight: 10,
            activeTrackColor: Palette.gold,
            inactiveTrackColor: Palette.wellEdge,
            thumbColor: Palette.card,
            overlayColor: Color(0x33FFC93C),
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: 12,
              elevation: 4,
            ),
            trackShape: RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: value,
            semanticFormatterCallback: (v) =>
                '$label ${tr.percent((v * 100).round())}',
            onChanged: onChanged,
            onChangeEnd: (_) {
              session.save();
              onEnd?.call();
            },
          ),
        ),
      ),
    ],
  );
}

/// A corner of the table, seen from above.
class _TableCorner extends CustomPainter {
  const _TableCorner(this.look);

  final TableLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 3.1;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = Palette.wellEdge)
      ..clipRect(Offset.zero & size)
      ..scale(scale)
      ..translate(-TableArt.bounds.left + 0.12, -TableArt.bounds.top + 0.12);
    TableArt.paint(canvas, look);
  }

  @override
  bool shouldRepaint(_TableCorner old) => old.look != look;
}

/// A picture to choose among others.
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.label,
    required this.chosen,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool chosen;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: chosen ? Palette.cloth : Palette.well,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: chosen ? Palette.gold : Palette.wellEdge,
            width: 3,
          ),
        ),
        child: Column(
          spacing: 4,
          children: [
            AspectRatio(aspectRatio: 1.15, child: child),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: Fonts.display(
                  16,
                  color: chosen ? Palette.gold : Palette.card,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// A value between two buttons.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.name,
    required this.index,
    required this.count,
    required this.onChanged,
    required this.child,
  });

  final String name;
  final int index;
  final int count;
  final ValueChanged<int> onChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconGameButton(
        key: Key('$name-previous'),
        icon: Icons.chevron_left_rounded,
        label: tr.less,
        onPressed: index > 0 ? () => onChanged(index - 1) : null,
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            child: FittedBox(fit: BoxFit.scaleDown, child: child),
          ),
        ),
      ),
      IconGameButton(
        key: Key('$name-next'),
        icon: Icons.chevron_right_rounded,
        label: tr.more,
        onPressed: index < count - 1 ? () => onChanged(index + 1) : null,
      ),
    ],
  );
}
