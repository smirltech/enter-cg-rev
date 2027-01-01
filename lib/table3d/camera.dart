import 'dart:math';
import 'dart:ui';

import 'package:vector_math/vector_math_64.dart';

/// The eye above the near side of the table.
///
/// World axes: x to the right, y up, z towards the player. One unit is the
/// width of a card and the table top is the plane y = 0.
class TableCamera {
  TableCamera() {
    forward = (target - eye)..normalize();
    up = right.cross(forward);
  }

  static final eye = Vector3(0, 6.4, 6.2);
  static final target = Vector3(0, 0, -0.4);
  static final right = Vector3(1, 0, 0);

  /// Half the horizontal field of view.
  static final _tanHalfWidth = tan(radians(18));

  late final Vector3 forward;
  late final Vector3 up;

  Size size = Size.zero;
  double _focal = 1;
  final Matrix4 _toScreen = Matrix4.identity();

  void resize(Size newSize) {
    size = newSize;
    _focal = newSize.width / 2 / _tanHalfWidth;
    final rowX = right * _focal + forward * (newSize.width / 2);
    final rowY = up * -_focal + forward * (newSize.height / 2);
    _toScreen
      ..setRow(0, Vector4(rowX.x, rowX.y, rowX.z, -rowX.dot(eye)))
      ..setRow(1, Vector4(rowY.x, rowY.y, rowY.z, -rowY.dot(eye)))
      ..setRow(2, Vector4(0, 0, 1, 0))
      ..setRow(3, Vector4(forward.x, forward.y, forward.z, -forward.dot(eye)));
  }

  Offset project(Vector3 point) {
    final v = _toScreen.transformed(Vector4(point.x, point.y, point.z, 1));
    return Offset(v.x / v.w, v.y / v.w);
  }

  /// The world point seen at [screen], [depth] units in front of the eye.
  Vector3 unproject(Offset screen, double depth) =>
      eye +
      (forward +
              right * ((screen.dx - size.width / 2) / _focal) -
              up * ((screen.dy - size.height / 2) / _focal)) *
          depth;

  /// Canvas transform for drawing on the flat plane z = 0 of [model].
  Matrix4 planeTransform(Matrix4 model) {
    final m = _toScreen.multiplied(model);
    // A canvas has no depth: keep the perspective, drop the z axis.
    return m
      ..setRow(2, Vector4(0, 0, 1, 0))
      ..setColumn(2, Vector4(0, 0, 1, 0));
  }
}
