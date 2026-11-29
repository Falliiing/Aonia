import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'design.dart';

class FrostedSurface extends StatelessWidget {
  const FrostedSurface({
    super.key,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(26)),
  });
  final Widget child;
  final BorderRadius radius;
  @override
  Widget build(BuildContext context) {
    final high = MediaQuery.highContrastOf(context);
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: high ? paper : paper.withValues(alpha: .83),
        borderRadius: radius,
        border: Border.all(color: Colors.white.withValues(alpha: .74)),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return ClipRRect(
      borderRadius: radius,
      child: high
          ? panel
          : BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: panel,
            ),
    );
  }
}
