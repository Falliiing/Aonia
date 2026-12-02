import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';

import '../studio/controller.dart';
import 'design.dart';

class CoverSwipe extends StatefulWidget {
  const CoverSwipe({
    super.key,
    required this.trackId,
    required this.child,
    this.previous,
    this.next,
  });

  factory CoverSwipe.forStudio(
    StudioController studio, {
    required Widget child,
  }) => CoverSwipe(
    trackId: studio.current?.id ?? '',
    previous: studio.canSkip(-1) ? () => unawaited(studio.skip(-1)) : null,
    next: studio.canSkip(1) ? () => unawaited(studio.skip(1)) : null,
    child: child,
  );

  final String trackId;
  final Widget child;
  final VoidCallback? previous, next;

  @override
  State<CoverSwipe> createState() => _CoverSwipeState();
}

class _CoverSwipeState extends State<CoverSwipe>
    with SingleTickerProviderStateMixin {
  static final _returnSpring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 500),
    bounce: .2,
  );
  late final _slide = AnimationController.unbounded(vsync: this);
  final _pointers = <int>{};
  String? _pointerTrack, _dragTrack;
  bool _multiTouch = false;
  double _distance = 0, _origin = 0;

  @override
  void didUpdateWidget(CoverSwipe oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackId != widget.trackId && _dragTrack != null) {
      _cancel();
    }
  }

  VoidCallback? _command(double direction) => direction < 0
      ? widget.next
      : direction > 0
      ? widget.previous
      : null;

  void _start(DragStartDetails _) {
    if (_multiTouch || _pointerTrack != widget.trackId) return;
    _dragTrack = widget.trackId;
    _distance = 0;
    _origin = _slide.value;
    _slide.stop();
  }

  void _update(DragUpdateDetails details) {
    if (_dragTrack != widget.trackId) return;
    _distance += details.primaryDelta ?? 0;
    if (quiet(context)) return;
    final width = context.size!.width;
    final range = (width * .20).clamp(8.0, 40.0);
    final available = _command(_distance) != null;
    final fraction = _distance / (_distance.abs() + 70);
    _slide.value =
        _origin * (1 - fraction.abs()) +
        fraction * range * (available ? 1 : .35);
  }

  void _end(DragEndDetails details) {
    final stillCurrent = _dragTrack == widget.trackId;
    final velocity = details.primaryVelocity ?? 0;
    final threshold = (context.size!.width * .22).clamp(26.0, 72.0);
    final flick =
        _distance.abs() >= 16 &&
        velocity.abs() >= 650 &&
        velocity.sign == _distance.sign;
    final action = stillCurrent && (_distance.abs() >= threshold || flick)
        ? _command(_distance)
        : null;
    _dragTrack = null;
    _settle(velocity);
    action?.call();
  }

  void _cancel() {
    _dragTrack = null;
    _settle();
  }

  void _settle([double velocity = 0]) {
    if (quiet(context) || _slide.value == 0) {
      _slide.value = 0;
      return;
    }
    _slide.animateWith(
      SpringSimulation(
        _returnSpring,
        _slide.value,
        0,
        (velocity * .08).clamp(-100.0, 100.0),
        tolerance: const Tolerance(distance: .25, velocity: 5),
        snapToEnd: true,
      ),
    );
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.previous != null || widget.next != null;
    final reduced = quiet(context);
    return Listener(
      onPointerDown: (event) {
        if (_pointers.isEmpty) {
          _multiTouch = false;
          _pointerTrack = widget.trackId;
        }
        _pointers.add(event.pointer);
        if (_pointers.length > 1) {
          _multiTouch = true;
          _cancel();
        }
      },
      onPointerUp: (event) => _pointers.remove(event.pointer),
      onPointerCancel: (event) => _pointers.remove(event.pointer),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: enabled ? _start : null,
        onHorizontalDragUpdate: enabled ? _update : null,
        onHorizontalDragEnd: enabled ? _end : null,
        onHorizontalDragCancel: enabled ? _cancel : null,
        child: AnimatedBuilder(
          animation: _slide,
          child: RepaintBoundary(child: widget.child),
          builder: (_, child) => Transform.translate(
            offset: Offset(reduced ? 0 : _slide.value, 0),
            transformHitTests: false,
            child: child,
          ),
        ),
      ),
    );
  }
}
