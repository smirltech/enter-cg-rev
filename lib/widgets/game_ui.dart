import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'palette.dart';

/// Played by every button. Set once by the app.
VoidCallback? uiClick;

enum ButtonLook {
  gold(Palette.gold, Palette.goldDark, Palette.ink),
  wood(Palette.wood, Palette.woodDark, Palette.card),
  red(Palette.red, Palette.redDark, Palette.card);

  const ButtonLook(this.face, this.side, this.text);

  final Color face;
  final Color side;
  final Color text;
}

/// A thick button that sinks under the finger.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.look = ButtonLook.gold,
    this.height = 52,
    this.radius = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.semanticLabel,
  });

  /// Null disables the button.
  final VoidCallback? onPressed;
  final Widget child;
  final ButtonLook look;
  final double height;
  final double radius;
  final EdgeInsets padding;
  final String? semanticLabel;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  static const _depth = 5.0;
  bool _down = false;
  bool _focused = false;

  void _press(bool down) => setState(() => _down = down);

  void _activate() {
    uiClick?.call();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final enabled = widget.onPressed != null;
    final corners = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _press(true) : null,
          onTapCancel: enabled ? () => _press(false) : null,
          onTapUp: enabled ? (_) => _press(false) : null,
          onTap: enabled ? _activate : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.4,
            child: Container(
              height: widget.height,
              decoration: BoxDecoration(
                color: look.side,
                borderRadius: corners,
                border: _focused
                    ? Border.all(
                        color: Palette.card,
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignOutside,
                      )
                    : null,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 4),
                    blurRadius: 6,
                  ),
                ],
              ),
              padding: EdgeInsets.only(
                top: _down ? _depth - 1 : 0,
                bottom: _down ? 1 : _depth,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: look.face,
                  borderRadius: corners,
                  border: Border(
                    top: BorderSide(
                      color: Color.lerp(look.face, Colors.white, 0.45)!,
                      width: 2,
                    ),
                  ),
                ),
                child: Padding(
                  padding: widget.padding,
                  child: Center(
                    widthFactor: 1,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: IconTheme.merge(
                        data: IconThemeData(color: look.text),
                        child: DefaultTextStyle.merge(
                          style: Fonts.display(20, color: look.text),
                          child: widget.child,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A square button with one picture.
class IconGameButton extends StatelessWidget {
  const IconGameButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.look = ButtonLook.wood,
    this.size = 46,
  });

  final IconData icon;

  /// Read aloud, not shown.
  final String label;
  final VoidCallback? onPressed;
  final ButtonLook look;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    child: GameButton(
      semanticLabel: label,
      onPressed: onPressed,
      look: look,
      height: size,
      radius: 14,
      padding: EdgeInsets.zero,
      child: Icon(icon, size: size * 0.6),
    ),
  );
}

/// An area sunk into the cloth.
class Well extends StatelessWidget {
  const Well({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Palette.wellEdge, width: 1.5),
      // The rail's shadow falls on the top of the hollow.
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Palette.wellEdge, Palette.well, Palette.well],
        stops: [0, 0.12, 1],
      ),
    ),
    padding: padding,
    child: child,
  );
}

/// How close a score is to the limit.
class ScoreBar extends StatelessWidget {
  const ScoreBar({super.key, required this.value, this.height = 10});

  final double value;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    padding: const EdgeInsets.all(2),
    decoration: BoxDecoration(
      color: Palette.wellEdge,
      borderRadius: BorderRadius.circular(height),
    ),
    alignment: Alignment.centerLeft,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (_, v, _) => FractionallySizedBox(
        widthFactor: v,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.gold,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      ),
    ),
  );
}

/// The cloth and wooden rail shared by every screen around the game.
class ClothScreen extends StatelessWidget {
  const ClothScreen({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.3),
          radius: 1.3,
          colors: [Palette.cloth, Palette.clothDark],
        ),
      ),
      child: Column(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Palette.wood,
                  Palette.woodMid,
                  Palette.wood,
                  Palette.woodMid,
                ],
                stops: [0, 0.35, 0.6, 1],
              ),
              border: Border(
                bottom: BorderSide(color: Palette.woodDark, width: 5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0x80000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  spacing: 14,
                  children: [
                    IconGameButton(
                      icon: Icons.arrow_back_rounded,
                      label: tr.back,
                      look: ButtonLook.gold,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Fonts.display(28).copyWith(
                          shadows: const [
                            Shadow(
                              color: Palette.woodDark,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: child,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// A wooden sign over the darkened table, arriving with a small bounce.
class GameDialog extends StatelessWidget {
  const GameDialog({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x99000000),
    child: Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.8, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: Container(
          width: 330,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Palette.wood, Palette.woodMid],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Palette.woodDark, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Well(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Fonts.display(28, color: Palette.gold),
                    ),
                    const SizedBox(height: 14),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Route<T> gameRoute<T>(Widget screen) => PageRouteBuilder<T>(
  pageBuilder: (_, _, _) => screen,
  transitionDuration: const Duration(milliseconds: 260),
  reverseTransitionDuration: const Duration(milliseconds: 200),
  transitionsBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);
