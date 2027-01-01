import 'dart:math';

import 'package:vector_math/vector_math_64.dart';

/// Position and orientation of a card. Its face looks along its local z axis
/// and the top of the picture is along its local y axis.
class Pose {
  const Pose(this.position, this.rotation);

  /// A card whose face looks towards [normal].
  factory Pose.looking(
    Vector3 position, {
    required Vector3 normal,
    required Vector3 up,
    double roll = 0,
  }) {
    final n = normal.normalized();
    final side = up.cross(n)..normalize();
    final top = n.cross(side);
    final r = side * cos(roll) + top * sin(roll);
    final u = top * cos(roll) - side * sin(roll);
    return Pose(position, Quaternion.fromRotation(Matrix3.columns(r, u, n)));
  }

  /// A card lying on the table or on a pile.
  factory Pose.flat(
    Vector3 position, {
    required bool faceUp,
    double roll = 0,
  }) => Pose.looking(
    position,
    normal: Vector3(0, faceUp ? 1 : -1, 0),
    up: Vector3(0, 0, -1),
    roll: roll,
  );

  final Vector3 position;
  final Quaternion rotation;

  Vector3 get normal => rotation.asRotationMatrix().getColumn(2);

  Matrix4 get matrix => Matrix4.identity()
    ..setRotation(rotation.asRotationMatrix())
    ..setTranslation(position);

  /// The way from here to [to], lifted by [arc] at half-way.
  Pose lerp(Pose to, double t, {double arc = 0}) {
    final p = position + (to.position - position) * t;
    p.y += sin(pi * t) * arc;
    return Pose(p, _slerp(rotation, to.rotation, t));
  }

  static Quaternion _slerp(Quaternion a, Quaternion b, double t) {
    var dot = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w;
    final sign = dot < 0 ? -1.0 : 1.0;
    dot *= sign;
    var wa = 1 - t;
    var wb = t;
    if (dot < 0.9995) {
      final angle = acos(dot);
      wa = sin((1 - t) * angle) / sin(angle);
      wb = sin(t * angle) / sin(angle);
    }
    wb *= sign;
    return Quaternion(
      a.x * wa + b.x * wb,
      a.y * wa + b.y * wb,
      a.z * wa + b.z * wb,
      a.w * wa + b.w * wb,
    )..normalize();
  }
}
