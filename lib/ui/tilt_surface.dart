import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';

import 'design.dart';

class TiltSurface extends StatefulWidget {
  const TiltSurface({super.key, required this.child, this.angle = .095});
  final Widget child;
  final double angle;
  @override
  State<TiltSurface> createState() => _TiltSurfaceState();
}

class _TiltSurfaceState extends State<TiltSurface> {
  Offset target = Offset.zero;
  void follow(PointerEvent event) {
    if (quiet(context) || event.kind == PointerDeviceKind.touch) return;
    final size = context.size;
    if (size == null || size.isEmpty) return;
    final next = Offset(
      (event.localPosition.dx / size.width * 2 - 1).clamp(-1, 1),
      (event.localPosition.dy / size.height * 2 - 1).clamp(-1, 1),
    );
    if (next != target) setState(() => target = next);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: follow,
    onHover: follow,
    onExit: (_) => setState(() => target = Offset.zero),
    child: TweenAnimationBuilder<Offset>(
      tween: Tween(end: quiet(context) ? Offset.zero : target),
      duration: motionTime(context, 220),
      curve: cleanEase,
      builder: (context, tilt, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, -.0012)
          ..rotateX(-tilt.dy * widget.angle)
          ..rotateY(tilt.dx * widget.angle),
        child: child,
      ),
      child: widget.child,
    ),
  );
}
