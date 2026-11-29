import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'design.dart';
import 'nav_geometry.dart';

class NavLens extends CustomPainter {
  NavLens(
    this.shader,
    this.image,
    this.frame,
    this.width,
    this.colors,
    this.contact, {
    this.rail = false,
  }) : super(repaint: image);
  static const capturePad = 36.0;
  final ui.FragmentShader? shader;
  final ValueNotifier<ui.Image?> image;
  final NavGeometry frame;
  final double width, contact;
  final bool rail;
  final StudioPalette colors;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size,
        capsule = RRect.fromRectAndRadius(
          rect.deflate(.8),
          Radius.circular(size.height / 2),
        );
    final program = shader, pixels = image.value;
    final path = Path()..addRRect(capsule);
    if (!colors.high) {
      canvas.save();
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(24))
          ..addRRect(capsule),
      );
      canvas.drawShadow(
        path,
        const Color(0xff202334).withValues(alpha: rail ? .26 : .34),
        rail ? 4 : 3,
        true,
      );
      canvas.restore();
    }
    if (!colors.high && pixels != null && program != null) {
      final origin =
          (rail ? NavGeometry.rail(width) : frame.lens).topLeft +
          Offset(frame.barShift, 0);
      program
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, width)
        ..setFloat(3, NavGeometry.height)
        ..setFloat(4, origin.dx)
        ..setFloat(5, origin.dy)
        ..setFloat(6, capturePad)
        ..setFloat(7, colors.dark ? 1 : 0)
        ..setFloat(8, rail ? 1 : 0)
        ..setImageSampler(0, pixels, filterQuality: ui.FilterQuality.low);
      canvas.drawRRect(capsule, Paint()..shader = program);
    } else {
      canvas.drawRRect(
        capsule,
        Paint()
          ..color = colors.high
              ? (rail ? colors.surface : colors.accentWash)
              : colors.surface.withValues(alpha: rail ? .075 : .18),
      );
    }
    if (!colors.high) {
      canvas.drawRRect(
        capsule,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              white.withValues(
                alpha: (rail ? .085 : .20) + .07 * contact.clamp(0.0, 1.0),
              ),
              white.withValues(alpha: .018),
              (rail ? colors.ink : colors.accent).withValues(
                alpha: rail ? .035 : .075,
              ),
            ],
            stops: const [0, .48, 1],
          ).createShader(rect),
      );
    }
    canvas.drawRRect(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = colors.high ? 1.7 : (rail ? 1 : 1.45)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors.high
              ? [
                  rail ? colors.ink : colors.accent,
                  rail ? colors.ink : colors.accent,
                ]
              : [
                  white.withValues(alpha: rail ? .83 : .97),
                  white.withValues(alpha: rail ? .16 : .36),
                  colors.ink.withValues(alpha: rail ? .12 : .21),
                  white.withValues(alpha: rail ? .62 : .89),
                ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(NavLens old) =>
      old.shader != shader ||
      old.image != image ||
      old.rail != rail ||
      (!rail && old.frame.lens != frame.lens) ||
      old.frame.barShift != frame.barShift ||
      old.width != width ||
      old.colors.dark != colors.dark ||
      old.colors.high != colors.high ||
      old.contact != contact;
}
