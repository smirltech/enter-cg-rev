import 'dart:async';

import 'package:material_ui/material_ui.dart';

OverlayEntry? _current;
Timer? _timer;

/// A short message, [bottom] above the edge of the screen, like an Android toast.
void showToast(
  BuildContext context,
  String message, {
  bool long = false,
  double bottom = 64,
}) {
  _timer?.cancel();
  _current?.remove();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: 24,
      right: 24,
      bottom: bottom,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: const Color(0xE6323232),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Text(
                message,
                style: const TextStyle(color: Colors.white, fontSize: 15),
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
