import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';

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
    previous: studio.canSkip(-1) ? () => studio.skip(-1) : null,
    next: studio.canSkip(1) ? () => studio.skip(1) : null,
    child: child,
  );

  final String trackId;
  final Widget child;
  // The detached player acknowledges by publishing a new trackId instead of
  // completing a local command. Its synchronous callbacks return null.
  final Future<void>? Function()? previous, next;

  @override
  State<CoverSwipe> createState() => _CoverSwipeState();
}

class _CoverSwipeState extends State<CoverSwipe> with TickerProviderStateMixin {
  static final _returnSpring = SpringDescription.withDurationAndBounce(
    duration: const Duration(milliseconds: 500),
    bounce: .2,
  );
  late final _slide = AnimationController.unbounded(vsync: this);
  late final _handoff = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && _exit != null) {
        setState(() => _exit = null);
      }
    });
  late final _motion = Listenable.merge([_slide, _handoff]);
  final _pointers = <int>{};
  String? _pointerTrack, _dragTrack;
  bool _multiTouch = false, _reduced = false;
  double _distance = 0, _origin = 0, _travel = 0, _entry = 0;
  Key _coverKey = UniqueKey();
  _CoverExit? _exit;
  Object? _pending;
  Timer? _remoteDeadline;

  double get _progress => cleanEase.transform(_handoff.value);
  double get _entryOffset => _entry * (1 - _progress) + _slide.value;
  double get _entryFade => stateEase.transform(_handoff.value);
  double get _exitFade => 1 - _entryFade;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = quiet(context);
    if (_reduced) {
      _exit = null;
      _entry = 0;
      _slide.value = 0;
      _handoff.value = 1;
    }
  }

  @override
  void didUpdateWidget(CoverSwipe oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackId == widget.trackId) return;
    final travel = _pending == null ? 0.0 : _travel;
    _clearPending();
    _dragTrack = null;
    final currentExit = _exit;
    final entryOpacity = currentExit == null ? 1.0 : _entryFade;
    final previous =
        currentExit != null && currentExit.opacity * _exitFade > entryOpacity
        ? _CoverExit(
            currentExit.key,
            currentExit.child,
            currentExit.at(_progress),
            0,
            currentExit.opacity * _exitFade,
          )
        : _CoverExit(_coverKey, oldWidget.child, _entryOffset, 0, entryOpacity);
    _coverKey = UniqueKey();
    _slide.value = 0;
    if (oldWidget.trackId.isEmpty || widget.trackId.isEmpty) {
      _exit = null;
      _entry = 0;
      _handoff.value = 1;
      return;
    }
    final reduced = quiet(context);
    // Both layers leave the release frame in the same direction. The outgoing
    // widget keeps its element (and decoded image) until the handoff completes.
    _exit = _CoverExit(
      previous.key,
      previous.child,
      previous.offset,
      reduced ? 0 : travel,
      previous.opacity,
    );
    _entry = reduced ? 0 : -travel;
    _handoff.duration = Duration(
      milliseconds: reduced
          ? 120
          : travel == 0
          ? 160
          : 240,
    );
    _handoff.forward(from: 0);
  }

  Future<void>? Function()? _command(double direction) => direction < 0
      ? widget.next
      : direction > 0
      ? widget.previous
      : null;

  void _start(DragStartDetails _) {
    if (_pending != null || _multiTouch || _pointerTrack != widget.trackId) {
      return;
    }
    _dragTrack = widget.trackId;
    _distance = 0;
    _origin = _slide.value;
    _slide.stop();
  }

  void _update(DragUpdateDetails details) {
    if (_dragTrack != widget.trackId) return;
    _distance += details.primaryDelta ?? 0;
    if (_reduced) return;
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
    final width = context.size!.width;
    final threshold = (width * .22).clamp(26.0, 72.0);
    final flick =
        _distance.abs() >= 16 &&
        velocity.abs() >= 650 &&
        velocity.sign == _distance.sign;
    final action = stillCurrent && (_distance.abs() >= threshold || flick)
        ? _command(_distance)
        : null;
    _dragTrack = null;
    if (action == null) {
      if (_pending == null) _settle(velocity);
      return;
    }
    final pending = _pending = Object();
    _travel = _distance.sign * (width * .20).clamp(10.0, 44.0);
    try {
      final completion = action();
      if (completion == null) {
        _remoteDeadline = Timer(
          const Duration(seconds: 5),
          () => _fail(pending),
        );
      } else {
        unawaited(_wait(completion, pending));
      }
    } catch (_) {
      _fail(pending);
    }
  }

  Future<void> _wait(Future<void> completion, Object pending) async {
    try {
      await completion;
    } catch (_) {
      // The cover never changes until playback confirms a different track.
    }
    if (!mounted || _pending != pending) return;
    await SchedulerBinding.instance.endOfFrame;
    _fail(pending);
  }

  void _fail(Object pending) {
    if (!mounted || _pending != pending) return;
    _clearPending();
    _settle();
  }

  void _clearPending() {
    _pending = null;
    _remoteDeadline?.cancel();
    _remoteDeadline = null;
  }

  void _cancel() {
    _dragTrack = null;
    if (_pending == null) _settle();
  }

  void _settle([double velocity = 0]) {
    if (_reduced || _slide.value == 0) {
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
    _clearPending();
    _slide.dispose();
    _handoff.dispose();
    super.dispose();
  }

  Widget _layer(Key key, Widget child, {_CoverExit? leaving}) =>
      AnimatedBuilder(
        key: key,
        animation: _motion,
        child: IgnorePointer(
          ignoring: leaving != null,
          child: ExcludeSemantics(
            excluding: leaving != null,
            child: RepaintBoundary(child: child),
          ),
        ),
        builder: (_, child) => Transform.translate(
          offset: Offset(
            _reduced ? 0 : leaving?.at(_progress) ?? _entryOffset,
            0,
          ),
          transformHitTests: false,
          child: Opacity(
            opacity: leaving != null ? leaving.opacity * _exitFade : _entryFade,
            child: child,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final enabled = widget.previous != null || widget.next != null;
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
        child: Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            if (_exit case final leaving?)
              _layer(leaving.key, leaving.child, leaving: leaving),
            _layer(_coverKey, widget.child),
          ],
        ),
      ),
    );
  }
}

class _CoverExit {
  const _CoverExit(
    this.key,
    this.child,
    this.offset,
    this.travel,
    this.opacity,
  );
  final Key key;
  final Widget child;
  final double offset, travel, opacity;
  double at(double progress) => offset + travel * progress;
}
