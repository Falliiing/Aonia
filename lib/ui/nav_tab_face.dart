import 'package:cupertino_ui/cupertino_ui.dart';

import 'design.dart';
import 'nav_geometry.dart';

class NavTabFace extends StatelessWidget {
  const NavTabFace({
    super.key,
    required this.index,
    required this.item,
    required this.proximity,
    required this.hovered,
    required this.focused,
    required this.colors,
  });

  final int index;
  final (IconData, IconData, String) item;
  final double proximity;
  final bool hovered, focused;
  final StudioPalette colors;

  @override
  Widget build(BuildContext context) {
    final reduce = quiet(context);
    final edgeColor = colors.surface.withValues(alpha: .94);
    final inkEdge = [
      for (final offset in const [
        Offset(-1, 0),
        Offset(1, 0),
        Offset(0, -1),
        Offset(0, 1),
      ])
        Shadow(color: edgeColor, offset: offset, blurRadius: 1.2),
    ];
    return TweenAnimationBuilder<double>(
      tween: Tween(end: hovered ? 1 : 0),
      duration: motionTime(context, 250),
      curve: stateEase,
      builder: (context, hover, child) {
        final color = Color.lerp(
          colors.ink,
          colors.accent,
          proximity + (1 - proximity) * hover * .55,
        )!;
        return Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: SizedBox(
                width: double.infinity,
                height: NavGeometry.railHeight,
                child: Opacity(
                  key: ValueKey('nav-hover-$index'),
                  opacity: hover,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        NavGeometry.railHeight / 2,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          white.withValues(
                            alpha: colors.high
                                ? .25
                                : colors.dark
                                ? .095
                                : .18,
                          ),
                          colors.accent.withValues(
                            alpha: colors.high ? .24 : .095,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: focused ? 1 : 0,
              duration: motionTime(context, stateDuration),
              curve: stateEase,
              child: SizedBox(
                width: double.infinity,
                height: NavGeometry.railHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.accent, width: 2),
                    borderRadius: BorderRadius.circular(32),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                height: NavGeometry.railHeight - 18,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Transform.translate(
                    offset: Offset(0, reduce ? 0 : -hover),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          key: ValueKey('nav-glyph-$index'),
                          dimension: 20,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: 1 - proximity,
                                child: Icon(
                                  item.$1,
                                  size: 20,
                                  color: color,
                                  shadows: inkEdge,
                                ),
                              ),
                              Opacity(
                                opacity: proximity,
                                child: Icon(
                                  item.$2,
                                  size: 20,
                                  color: color,
                                  shadows: inkEdge,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.$3,
                          style: type(
                            12,
                            height: 1.17,
                            weight: FontWeight.w600,
                            color: color,
                          ).copyWith(shadows: inkEdge),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
