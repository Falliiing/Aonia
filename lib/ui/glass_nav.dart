import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'design.dart';
import 'nav_follower.dart';
import 'nav_geometry.dart';
import 'nav_lens.dart';
import 'nav_tab_face.dart';
import 'water_scene.dart';

class GlassNav extends StatefulWidget {
  const GlassNav({
    super.key,
    required this.index,
    required this.onSelect,
    required this.scene,
  }) : assert(index >= 0 && index < NavGeometry.count);
  final int index;
  final ValueChanged<int> onSelect;
  final WaterSceneLink scene;
  @override
  State<GlassNav> createState() => _GlassNavState();
}

class _GlassNavState extends State<GlassNav> with TickerProviderStateMixin {
  static const items = [
    (CupertinoIcons.compass, CupertinoIcons.compass_fill, '推荐'),
    (CupertinoIcons.search, CupertinoIcons.search, '搜索'),
    (
      CupertinoIcons.bubble_left_bubble_right,
      CupertinoIcons.bubble_left_bubble_right_fill,
      '私信',
    ),
    (CupertinoIcons.person, CupertinoIcons.person_fill, '主页'),
  ];
  final _target = GlobalKey(), _image = ValueNotifier<ui.Image?>(null);
  late final _position = NavFollower(this, widget.index.toDouble());
  late final _contact = AnimationController.unbounded(vsync: this);
  late final _motion = Listenable.merge([_position, _contact]);
  final _nodes = List.generate(items.length, (_) => FocusNode());
  ui.FragmentShader? _shader, _railShader;
  int? _finger, _pending, _focus, _hover;
  VelocityTracker? _tracker;
  bool _dragging = false, _queued = false;
  late int _destination = widget.index;
  double _width = 0, _ratio = 1, _start = 0, _dragTarget = 0;
  Offset _down = Offset.zero;

  @override
  void initState() {
    super.initState();
    widget.scene.onChanged = _captureSoon;
    _load();
  }

  Future<void> _load() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
      if (!mounted) return;
      setState(() {
        _shader = program.fragmentShader();
        _railShader = program.fragmentShader();
      });
      _captureSoon();
    } on Exception {
      return;
    }
  }

  void _captureSoon() {
    if (_queued || !mounted || _shader == null) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted || MediaQuery.highContrastOf(context)) return;
      final target = _target.currentContext?.findRenderObject();
      if (target is! RenderBox || !target.hasSize) return;
      final next = widget.scene.sample(target, NavLens.capturePad, _ratio);
      if (next != null) {
        final old = _image.value;
        _image.value = next;
        old?.dispose();
      }
    });
  }

  void _inflate(double end, {bool pop = false}) {
    if (quiet(context)) {
      _contact.value = 0;
      return;
    }
    final velocity = pop
        ? math.max(_contact.velocity, 22 * (1 - _contact.value.clamp(0.0, 1.0)))
        : _contact.velocity;
    if (_contact.value == end && velocity == 0) {
      _contact.stop();
      return;
    }
    _contact.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: Duration(milliseconds: end == 0 ? 320 : 220),
          bounce: end == 0 ? .32 : .18,
        ),
        _contact.value,
        end,
        velocity,
        snapToEnd: true,
      ),
    );
  }

  void _finish(int index, {bool commit = true, bool keyboard = false}) {
    _finger = null;
    _pending = null;
    _tracker = null;
    _dragging = false;
    _destination = index;
    if (quiet(context)) {
      _position.jumpTo(index.toDouble());
      _contact.value = 0;
    } else {
      _inflate(0, pop: !keyboard && commit && index != widget.index);
      _position.aim(index.toDouble(), tracking: false);
    }
    if (commit && widget.index != index) widget.onSelect(index);
  }

  void _onDown(PointerDownEvent event) {
    if (_finger != null || event.buttons != kPrimaryButton) return;
    _finger = event.pointer;
    if (_hover != null) setState(() => _hover = null);
    _down = event.localPosition;
    _dragging = false;
    final geometry = _frame(_width, quiet(context));
    final at = NavGeometry.tabAt(_down.dx - geometry.barShift, _width);
    _pending = at.round().clamp(0, items.length - 1);
    _start =
        geometry.lens
            .shift(Offset(geometry.barShift, 0))
            .inflate(2)
            .contains(_down)
        ? _position.value
        : at;
    _dragTarget = _start;
    _tracker = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _position.aim(_position.value, tracking: true);
    _inflate(1);
  }

  void _onMove(PointerMoveEvent event) {
    if (_finger != event.pointer) return;
    _tracker?.addPosition(event.timeStamp, event.position);
    final distance = event.localPosition - _down;
    if (!_dragging) {
      if (distance.dy.abs() > 10 && distance.dy.abs() > distance.dx.abs()) {
        _finish(widget.index, commit: false);
        return;
      }
      if (distance.dx.abs() < 5) return;
      _dragging = true;
    }
    _dragTarget = _start + distance.dx / NavGeometry.slot(_width);
    if (quiet(context)) {
      _position.jumpTo(_dragTarget.clamp(0.0, items.length - 1.0));
    } else {
      _position.aim(_dragTarget, tracking: true);
    }
  }

  void _onUp(PointerUpEvent event) {
    if (_finger != event.pointer) return;
    if (!_dragging) {
      _finish(_pending ?? widget.index);
      return;
    }
    _tracker?.addPosition(event.timeStamp, event.position);
    final velocity =
        ((_tracker?.getVelocity().pixelsPerSecond.dx ?? 0) /
                NavGeometry.slot(_width))
            .clamp(-9.0, 9.0);
    final released =
        _start + (event.localPosition.dx - _down.dx) / NavGeometry.slot(_width);
    final projected =
        released + (quiet(context) ? 0.0 : (velocity * .035).clamp(-.30, .30));
    _finish(projected.round().clamp(0, items.length - 1));
  }

  void _updateHover(Offset? pointer) {
    int? next;
    if (pointer != null && _finger == null && _width > 0) {
      final shift = NavGeometry.measure(_width, _position.value).barShift;
      final local = pointer - Offset(shift, 0);
      if (NavGeometry.rail(_width).contains(local)) {
        next = NavGeometry.tabAt(
          local.dx,
          _width,
        ).round().clamp(0, items.length - 1);
      }
    }
    if (_hover != next) setState(() => _hover = next);
  }

  @override
  void didUpdateWidget(GlassNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene != widget.scene) {
      oldWidget.scene.onChanged = null;
      widget.scene.onChanged = _captureSoon;
      _captureSoon();
    }
    if (oldWidget.index != widget.index &&
        (_finger != null || _destination != widget.index)) {
      _finish(widget.index, commit: false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ratio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 4.0);
    if (quiet(context)) {
      _position.jumpTo(
        _dragging
            ? _dragTarget.clamp(0.0, items.length - 1.0)
            : widget.index.toDouble(),
      );
      _contact.value = 0;
    }
    _captureSoon();
  }

  @override
  void dispose() {
    widget.scene.onChanged = null;
    for (final node in _nodes) {
      node.dispose();
    }
    _position.dispose();
    _contact.dispose();
    _image.value?.dispose();
    _image.dispose();
    _shader?.dispose();
    _railShader?.dispose();
    super.dispose();
  }

  void _keyboard(int index) {
    _nodes[index].requestFocus();
    _finish(index, keyboard: true);
  }

  NavGeometry _frame(double width, bool reduced) => NavGeometry.measure(
    width,
    _position.value,
    contact: _contact.value,
    speed: _position.velocity,
    reduced: reduced,
  );

  Widget _tab(int index, NavGeometry frame, StudioPalette colors) {
    final item = items[index],
        proximity = (1.0 - (frame.position - index).abs()).clamp(0.0, 1.0);
    return Expanded(
      child: Semantics(
        key: ValueKey('nav-$index'),
        label: item.$3,
        button: true,
        selected: index == widget.index,
        inMutuallyExclusiveGroup: true,
        onTap: () => _finish(index),
        excludeSemantics: true,
        child: FocusableActionDetector(
          focusNode: _nodes[index],
          mouseCursor: SystemMouseCursors.click,
          onShowFocusHighlight: (show) => setState(() {
            if (show) {
              _focus = index;
            } else if (_focus == index) {
              _focus = null;
            }
          }),
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.arrowRight): _Step(1),
            SingleActivator(LogicalKeyboardKey.arrowLeft): _Step(-1),
          },
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _keyboard(index);
                return null;
              },
            ),
            _Step: CallbackAction<_Step>(
              onInvoke: (intent) {
                _keyboard((index + intent.delta).clamp(0, items.length - 1));
                return null;
              },
            ),
          },
          child: NavTabFace(
            index: index,
            item: item,
            proximity: proximity,
            hovered: _hover == index && index != widget.index,
            focused: _focus == index,
            colors: colors,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context), reduce = quiet(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        if (_width != bounds.maxWidth) {
          _width = bounds.maxWidth;
          _captureSoon();
        }
        return SizedBox(
          key: _target,
          height: NavGeometry.height,
          child: ClipPath(
            clipper: _DockHitPath(_motion, (width) => _frame(width, reduce)),
            clipBehavior: Clip.none,
            child: MouseRegion(
              onEnter: (event) => _updateHover(event.localPosition),
              onHover: (event) => _updateHover(event.localPosition),
              onExit: (_) => _updateHover(null),
              child: Listener(
                onPointerDown: _onDown,
                onPointerMove: _onMove,
                onPointerUp: (event) {
                  _onUp(event);
                  if (event.kind == PointerDeviceKind.mouse) {
                    _updateHover(event.localPosition);
                  }
                },
                onPointerCancel: (event) {
                  if (event.pointer == _finger) {
                    _finish(widget.index, commit: false);
                  }
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedBuilder(
                  animation: _motion,
                  builder: (context, _) {
                    final frame = _frame(_width, reduce);
                    return Transform.translate(
                      key: const ValueKey('dock-offset'),
                      offset: Offset(frame.barShift, 0),
                      child: Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fromRect(
                            rect: NavGeometry.rail(_width),
                            child: CustomPaint(
                              key: const ValueKey('glass-rail'),
                              painter: NavLens(
                                _railShader,
                                _image,
                                frame,
                                _width,
                                colors,
                                0,
                                rail: true,
                              ),
                            ),
                          ),
                          Positioned.fromRect(
                            rect: frame.lens,
                            child: CustomPaint(
                              key: const ValueKey('glass-lens'),
                              painter: NavLens(
                                _shader,
                                _image,
                                frame,
                                _width,
                                colors,
                                _contact.value,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: NavGeometry.inset,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (
                                  var index = 0;
                                  index < items.length;
                                  index++
                                )
                                  _tab(index, frame, colors),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DockHitPath extends CustomClipper<Path> {
  _DockHitPath(Listenable motion, this.frame) : super(reclip: motion);
  final NavGeometry Function(double width) frame;

  @override
  Path getClip(Size size) {
    final current = frame(size.width);
    final offset = Offset(current.barShift, 0);
    final path = Path();
    for (final bounds in [NavGeometry.rail(size.width), current.lens]) {
      path.addRRect(
        RRect.fromRectAndRadius(
          bounds.shift(offset),
          Radius.circular(bounds.height / 2),
        ),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(_DockHitPath oldClipper) => oldClipper.frame != frame;
}

class _Step extends Intent {
  const _Step(this.delta);
  final int delta;
}
