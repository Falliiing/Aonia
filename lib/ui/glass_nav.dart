import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'water_scene.dart';

class GlassNav extends StatefulWidget {
  const GlassNav({
    super.key,
    required this.index,
    required this.onSelect,
    required this.scene,
  });
  final int index;
  final ValueChanged<int> onSelect;
  final WaterSceneLink scene;
  @override
  State<GlassNav> createState() => _GlassNavState();
}

class _GlassNavState extends State<GlassNav>
    with SingleTickerProviderStateMixin {
  static const padding = 9.0;
  static const items = [
    (Icons.explore_outlined, '推荐'),
    (Icons.bar_chart_rounded, '榜单'),
    (Icons.favorite_border_rounded, '喜欢'),
    (Icons.person_outline_rounded, '我的'),
  ];
  static Future<ui.FragmentProgram>? _program;
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  final _image = ValueNotifier<ui.Image?>(null);
  final _target = GlobalKey();
  ui.FragmentShader? _shader;
  bool _queued = false, _dragging = false;
  late int _settlingTo = widget.index;
  double _width = 0, _ratio = 1, _grabOffset = 0;
  @override
  void initState() {
    super.initState();
    widget.scene.onChanged = _captureSoon;
    _load();
  }

  Future<void> _load() async {
    try {
      final program = await (_program ??= ui.FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      ));
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
      _captureSoon();
    } catch (_) {
      _program = null;
    }
  }

  void _captureSoon() {
    if (_queued || !mounted || _shader == null) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted || MediaQuery.highContrastOf(context)) return;
      final box = _target.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) return;
      final next = widget.scene.sample(box, padding, _ratio);
      if (next == null) return;
      final old = _image.value;
      _image.value = next;
      old?.dispose();
    });
  }

  void _settle(int index, [double? velocity]) {
    _settlingTo = index;
    if (quiet(context)) {
      _position.value = index.toDouble();
      return;
    }
    _position.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: const Duration(milliseconds: 330),
          bounce: .12,
        ),
        _position.value,
        index.toDouble(),
        velocity ?? _position.velocity,
        snapToEnd: true,
      ),
    );
  }

  void _select(int index, [double? velocity]) {
    _dragging = false;
    _settle(index, velocity);
    if (index != widget.index) widget.onSelect(index);
  }

  void _cancelDrag() {
    if (!_dragging) return;
    _dragging = false;
    _settle(widget.index);
  }

  @override
  void didUpdateWidget(GlassNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene != widget.scene) {
      oldWidget.scene.onChanged = null;
      widget.scene.onChanged = _captureSoon;
      _captureSoon();
    }
    if (oldWidget.index != widget.index && _settlingTo != widget.index) {
      _dragging = false;
      _settle(widget.index);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ratio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
    if (quiet(context) && !_dragging) _position.value = widget.index.toDouble();
    _captureSoon();
  }

  @override
  void dispose() {
    widget.scene.onChanged = null;
    _image.value?.dispose();
    _image.dispose();
    _shader?.dispose();
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final high = MediaQuery.highContrastOf(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        if (_width != bounds.maxWidth) {
          _width = bounds.maxWidth;
          _captureSoon();
        }
        final slot = (_width - 12) / items.length;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [
              BoxShadow(
                color: Color(0x200e3027),
                blurRadius: 17,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: SizedBox(
              key: _target,
              height: 66,
              child: Listener(
                onPointerCancel: (_) => _cancelDrag(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  dragStartBehavior: DragStartBehavior.down,
                  onHorizontalDragStart: (details) {
                    _dragging = true;
                    _position.stop();
                    final at = (details.localPosition.dx - 6) / slot - .5;
                    _grabOffset = (at - _position.value).abs() <= .5
                        ? _position.value - at
                        : 0;
                  },
                  onHorizontalDragUpdate: (details) {
                    if (!_dragging) return;
                    _position.value =
                        ((details.localPosition.dx - 6) / slot -
                                .5 +
                                _grabOffset)
                            .clamp(0.0, 3.0);
                  },
                  onHorizontalDragCancel: _cancelDrag,
                  onHorizontalDragEnd: (details) {
                    if (!_dragging) return;
                    final velocity = (details.primaryVelocity ?? 0) / slot;
                    final projected =
                        _position.value +
                        (quiet(context)
                            ? 0.0
                            : (velocity * .055).clamp(-.55, .55));
                    _select(
                      projected.round().clamp(0, 3),
                      velocity.clamp(-10, 10),
                    );
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        child: CustomPaint(
                          key: const ValueKey('water-optics'),
                          painter: _Optics(_shader, _image, _position, high),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            for (final (index, item) in items.indexed)
                              Expanded(
                                child: SpringTap(
                                  key: ValueKey('nav-$index'),
                                  label: item.$2,
                                  selected: index == widget.index,
                                  hint: false,
                                  radius: 32,
                                  onTap: () => _select(index),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        item.$1,
                                        size: 21,
                                        color: index == widget.index
                                            ? pine
                                            : ink,
                                        shadows: const [
                                          Shadow(
                                            color: Colors.white,
                                            blurRadius: 3,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 7),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            item.$2,
                                            style:
                                                type(
                                                  11,
                                                  weight: index == widget.index
                                                      ? FontWeight.w800
                                                      : FontWeight.w600,
                                                ).copyWith(
                                                  shadows: const [
                                                    Shadow(
                                                      color: Colors.white,
                                                      blurRadius: 4,
                                                    ),
                                                  ],
                                                ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Optics extends CustomPainter {
  _Optics(this.shader, this.image, this.position, this.high)
    : super(repaint: Listenable.merge([image, position]));
  final ui.FragmentShader? shader;
  final ValueNotifier<ui.Image?> image;
  final AnimationController position;
  final bool high;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final capsule = RRect.fromRectAndRadius(
      rect.deflate(.65),
      const Radius.circular(40),
    );
    final centerX =
        6 + (size.width - 12) / 4 * (position.value.clamp(-.06, 3.06) + .5);
    final stretch = math.min(4.0, position.velocity.abs() * .32);
    final drop = Rect.fromCenter(
      center: Offset(centerX, 23),
      width: 38 + 2 * stretch,
      height: 38 - .44 * stretch,
    );
    final pixels = image.value, program = shader;
    if (!high && pixels != null && program != null) {
      program
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, _GlassNavState.padding)
        ..setFloat(3, centerX)
        ..setFloat(4, stretch)
        ..setImageSampler(0, pixels);
      canvas.drawRRect(capsule, Paint()..shader = program);
    } else {
      canvas.drawRRect(
        capsule,
        Paint()..color = high ? paper : const Color(0x93f6faf7),
      );
    }
    canvas.drawRRect(
      capsule,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x59ffffff), Color(0x12ffffff), Color(0x28d5e6df)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = high ? muted : const Color(0xbbffffff),
    );
    canvas.drawOval(
      drop,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: high
              ? [acid, acid]
              : const [Color(0x449fc6b3), Color(0x1bddf6dd), Color(0x65689c8b)],
        ).createShader(drop),
    );
    canvas.drawOval(
      drop,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = high ? pine : const Color(0xa985a99b),
    );
    canvas.drawArc(
      drop.deflate(1.4),
      3.55,
      1.4,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.6
        ..color = const Color(0xdfffffff),
    );
  }

  @override
  bool shouldRepaint(_Optics old) =>
      old.shader != shader ||
      old.high != high ||
      old.position != position ||
      old.image != image;
}
