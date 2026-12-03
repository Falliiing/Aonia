import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import 'design.dart';

class AmbientMotion extends StatefulWidget {
  const AmbientMotion({
    super.key,
    required this.enabled,
    required this.period,
    required this.builder,
  });
  final bool enabled;
  final Duration period;
  final Widget Function(BuildContext, ValueListenable<double>) builder;

  @override
  State<AmbientMotion> createState() => _AmbientMotionState();
}

class _AmbientMotionState extends State<AmbientMotion> {
  final phase = ValueNotifier(0.0);
  Timer? timer;
  late final AppLifecycleListener lifecycle;
  AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
  bool visible = false, reduced = false;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onStateChange: (value) {
        state = value;
        sync();
      },
    );
  }

  void sync() {
    final foreground =
        state == null ||
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (widget.enabled && visible && foreground && !reduced) {
      if (timer != null) return;
      // These subpixel changes don't need a ticker on every display frame.
      const interval = Duration(milliseconds: 40);
      final start = phase.value;
      timer = Timer.periodic(interval, (clock) {
        phase.value =
            (start +
                clock.tick *
                    interval.inMilliseconds /
                    widget.period.inMilliseconds) %
            1;
      });
    } else {
      stop();
    }
  }

  void stop() {
    timer?.cancel();
    timer = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);
    reduced = quiet(context) || MediaQuery.highContrastOf(context);
    sync();
  }

  @override
  void didUpdateWidget(AmbientMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) stop();
    sync();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, reduced ? kAlwaysDismissedAnimation : phase);

  @override
  void dispose() {
    stop();
    lifecycle.dispose();
    phase.dispose();
    super.dispose();
  }
}

class PlayerAmbience extends StatelessWidget {
  const PlayerAmbience({super.key, required this.playing});
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    if (colors.high) return const SizedBox.shrink();
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, .28, .62, 1],
                  colors: [
                    Color.fromRGBO(13, 14, 18, colors.dark ? .23 : .065),
                    clear,
                    clear,
                    Color.fromRGBO(13, 14, 18, colors.dark ? .38 : .14),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: LayoutBuilder(
              builder: (context, bounds) => SizedBox(
                height: 66,
                child: AmbientMotion(
                  enabled: playing,
                  period: const Duration(seconds: 32),
                  builder: (context, phase) => ClipRect(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        for (var layer = 0; layer < 3; layer++)
                          OverflowBox(
                            minWidth: bounds.maxWidth + 56,
                            maxWidth: bounds.maxWidth + 56,
                            child: AnimatedBuilder(
                              animation: phase,
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: _WaterBand(
                                    layer,
                                    (layer == 1
                                            ? colors.accent
                                            : Color.lerp(
                                                colors.ink,
                                                colors.paper,
                                                .6,
                                              )!)
                                        .withValues(
                                          alpha: colors.dark
                                              ? [.07, .065, .13][layer]
                                              : [.055, .065, .09][layer],
                                        ),
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                              ),
                              builder: (_, child) {
                                final angle =
                                    phase.value * 2 * math.pi + layer * 1.8;
                                return Transform.translate(
                                  key: ValueKey(('player-wave', layer)),
                                  offset: Offset(
                                    math.sin(angle) * (20 - layer * 4),
                                    math.cos(angle) * (2.2 - layer * .4),
                                  ),
                                  child: child,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaterBand extends CustomPainter {
  const _WaterBand(this.layer, this.color);
  final int layer;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, y = 16.0 + layer * 13;
    final relief = 14.0 - layer * 2;
    final drift = (layer - 1) * w * .09;
    final shore = Path()
      ..moveTo(-1, y + relief * .42)
      ..cubicTo(
        w * .14 + drift,
        y - relief,
        w * .27 + drift,
        y - relief,
        w * .44 + drift,
        y + relief * .26,
      )
      ..cubicTo(
        w * .62 + drift,
        y + relief * 1.7,
        w * .79 + drift,
        y - relief * .78,
        w + 1,
        y + relief * .10,
      )
      ..lineTo(w + 1, size.height + 4)
      ..lineTo(-1, size.height + 4)
      ..close();
    canvas.drawPath(shore, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WaterBand oldDelegate) =>
      oldDelegate.color != color || oldDelegate.layer != layer;
}
