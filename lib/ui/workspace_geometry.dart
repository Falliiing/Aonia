import 'dart:math' as math;
import 'dart:ui';

import 'nav_geometry.dart';

bool desktopWorkspace(Size size) =>
    size.width >= 760 && size.height >= 370 && size.width / size.height >= 1.16;
double sidebarWidth(double width) => (width * .192).clamp(184.0, 228.0);

class DockPath {
  DockPath(this.size, this.side, {this.verticalCount = 4, this.slots = 4});
  final int verticalCount, slots;
  final Size size;
  final double side;
  double get top => 5;
  Offset get first => Offset.lerp(
    Offset(5 + (size.width - 10) / 8, size.height / 2),
    Offset(size.width / 2, top + (size.height - 2 * top) / (2 * verticalCount)),
    side,
  )!;
  Offset get step => Offset(
    (size.width - 10) / 4 * (1 - side),
    (size.height - 2 * top) / verticalCount * side,
  );
  double get length => step.distance * slots + 10;
  Offset get unit => step / math.max(.01, step.distance);
  double along(Offset offset) => offset.dx * unit.dx + offset.dy * unit.dy;
  double index(Offset point) =>
      along(point - first) / math.max(1, step.distance);
  Rect get rail => Rect.lerp(
    Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width,
      height: 58,
    ),
    Rect.fromLTWH(0, 1, size.width, size.height - 2),
    side,
  )!;
  Rect face(int index) => Rect.fromCenter(
    center: first + step * index.toDouble(),
    width: lerpDouble((size.width - 10) / 4, size.width, side)!,
    height: lerpDouble(88, (size.height - 2 * top) / verticalCount, side)!,
  );
  Rect lens(NavGeometry frame) {
    final displacement = (frame.lens.center.dx - 5 - step.distance / 2);
    final extra = frame.lens.width - step.distance;
    return Rect.fromCenter(
      center: first + unit * displacement,
      width: lerpDouble(
        (size.width - 10) / 4 + extra,
        size.width - 4 + (frame.lens.height - 70) * .52,
        side,
      )!,
      height: lerpDouble(
        frame.lens.height,
        (size.height - 2 * top) / verticalCount - 5 + extra * .64,
        side,
      )!,
    );
  }

  double radius(Rect rect) =>
      lerpDouble(rect.height / 2, math.min(27, rect.height / 2), side)!;
}
