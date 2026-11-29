import 'dart:math' as math;
import 'dart:ui';

class NavGeometry {
  const NavGeometry(this.lens, this.barShift, this.position);
  final Rect lens;
  final double barShift, position;
  static const inset = 5.0, count = 4, height = 88.0, railHeight = 58.0;
  static const edgeTravel = 22.0;
  static Rect rail(double width) =>
      Rect.fromLTWH(0, (height - railHeight) / 2, width, railHeight);
  static double slot(double width, [int slots = count]) =>
      (width - 2 * inset) / slots;
  static double tabAt(double pixel, double width) =>
      (pixel - inset) / slot(width) - .5;
  static double _resist(double distance, double limit) =>
      limit * distance / (distance + limit);

  static NavGeometry measure(
    double width,
    double raw, {
    double contact = 0,
    double speed = 0,
    bool reduced = false,
    int slots = count,
  }) {
    final cell = slot(width, slots), position = raw.clamp(0.0, slots - 1.0);
    final overflow = reduced ? 0.0 : (raw - position) * cell;
    final pressure = _resist(overflow.abs(), 28) / 28;
    final shift =
        overflow.sign *
        _resist(math.max(0, overflow.abs() - edgeTravel) * .36, 14);
    final lift = reduced ? 0.0 : contact.clamp(-.2, 1.25);
    final stretch = reduced
        ? 0.0
        : _resist(speed.abs() * 2.6, 14) * (1 - pressure);
    final lensWidth = cell + 2 + 3 * lift + stretch - 23 * pressure;
    final lensHeight =
        railHeight + 12 + 6 * lift + 9 * pressure - stretch * .33;
    final center =
        inset + cell * (position + .5) + overflow.sign * pressure * 9;
    return NavGeometry(
      Rect.fromCenter(
        center: Offset(center, height / 2),
        width: lensWidth,
        height: lensHeight,
      ),
      shift,
      position,
    );
  }
}
