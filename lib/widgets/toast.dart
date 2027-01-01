import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'palette.dart';

OverlayEntry? _current;
Timer? _timer;

/// A short message, [bottom] above the edge of the screen, on a slip of card.
void showToast(
  BuildContext context,
  String message, {
  bool long = false,
  double bottom = 64,
}) {
  hideToast();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 24,
      right: 24,
      bottom: bottom,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: Palette.card,
            elevation: 6,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                message,
                style: Fonts.body(16, color: Palette.ink, strong: true),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  _current = entry;
  Overlay.of(context).insert(entry);
  _timer = Timer(Duration(milliseconds: long ? 3500 : 2000), () {
    entry.remove();
    _current = null;
  });
}

/// Takes the message away at once, when it no longer applies.
void hideToast() {
  _timer?.cancel();
  _current?.remove();
  _current = null;
}
