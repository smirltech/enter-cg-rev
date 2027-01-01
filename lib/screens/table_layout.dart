import 'dart:math';
import 'dart:ui';

/// Where everything sits on the table, using the original proportions.
class TableLayout {
  TableLayout(this.size, {this.top = 0, this.bottom = 0})
    : card = Size(
        size.width * _sheetWidth / 13,
        size.width * _sheetWidth * _sheetRatio / 5,
      );

  /// Cards visible at once in the user's hand.
  static const handSize = 7;

  /// The card sheet is as wide as 2.25 screens, and 0.7 times as high.
  static const _sheetWidth = 2.25;
  static const _sheetRatio = 0.7;

  final Size size;

  /// Space taken by a camera cut-out or a gesture bar.
  final double top;
  final double bottom;

  final Size card;

  /// Shrinks the texts a little on narrow phones so that they do not overlap.
  double get textScale => (size.width / 400).clamp(0.7, 1.2);

  Rect _at(double x, double y) => Offset(x, y) & card;

  double get _middle => (size.height - card.height) / 2;

  /// The [index]-th card of the deck or discard pile, counted from the bottom.
  Rect deckCard(int index) => _at(
    size.width / 2 - card.width - 10 - index * 0.2,
    _middle - index * 0.15,
  );
  Rect discardCard(int index) =>
      _at(size.width / 2 + 10 - index * 0.2, _middle - index * 0.3);

  Rect oppCard(int index, int count) {
    final step = count < 2
        ? 10.0
        : min(10.0, (size.width - card.width) / (count - 1));
    return _at(index * step, top + 65);
  }

  Rect myCard(int index) {
    final step = min(
      card.width - 10,
      (size.width - card.width) / (handSize - 1),
    );
    return _at(index * step, size.height - bottom - card.height - 45);
  }

  /// The dragged card hangs from the finger.
  Rect draggedCard(Offset finger) => _at(finger.dx - 30, finger.dy - 70);

  double get myCountTop => myCard(0).top - 25;

  Rect get previousArrow => Rect.fromLTWH(10, myCard(0).top - 47, 32, 32);
  Rect get nextArrow =>
      Rect.fromLTWH(size.width - 42, myCard(0).top - 47, 32, 32);
}
