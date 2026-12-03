part of 'lyric_view.dart';

typedef _LineSpec = ({
  double width,
  TextStyle style,
  TextScaler scaler,
  TextDirection direction,
  Locale? locale,
  TextHeightBehavior? behavior,
  double padding,
});

class _LineMap {
  _LineMap(this.lines, this.spec) {
    final painter = TextPainter(
      textDirection: spec.direction,
      textScaler: spec.scaler,
      locale: spec.locale,
      textHeightBehavior: spec.behavior,
    );
    final repeated = <String, double>{};
    try {
      for (final line in lines) {
        final height = repeated.putIfAbsent(line.text, () {
          painter.text = TextSpan(style: spec.style, text: line.text);
          painter.layout(maxWidth: spec.width);
          return painter.height.ceilToDouble() + 2 * spec.padding;
        });
        starts.add(starts.last + height);
      }
    } finally {
      painter.dispose();
    }
  }
  final List<LyricLine> lines;
  final _LineSpec spec;
  final starts = <double>[0];
  double extent(int index) => starts[index + 1] - starts[index];
}

class _ScoreController extends ScrollController {
  _ScoreController() : super(keepScrollOffset: false);
  bool reduceMotion = false;
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _ScorePosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    reduced: () => reduceMotion,
  );
  void follow(double offset, {required bool animate}) =>
      (position as _ScorePosition).glide(
        offset,
        animate: animate,
        wheel: false,
      );
}

class _ScoreRows extends SliverChildBuilderDelegate {
  _ScoreRows(this.map, NullableIndexedWidgetBuilder builder)
    : super(
        builder,
        childCount: map.lines.length,
        addAutomaticKeepAlives: false,
      );
  final _LineMap map;
  @override
  double estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) => map.starts.last;
}

class _ScoreGlide extends BallisticScrollActivity {
  _ScoreGlide(
    ScrollActivityDelegate delegate,
    Simulation simulation,
    TickerProvider vsync,
    this.target,
    this.wheel,
  ) : super(delegate, simulation, vsync, false);
  final double target;
  final bool wheel;

  @override
  void applyNewDimensions() {
    final position = delegate as ScrollPosition;
    if (target < position.minScrollExtent || target > position.maxScrollExtent) {
      delegate.goIdle();
    }
  }
}

class _ScorePosition extends ScrollPositionWithSingleContext {
  _ScorePosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    required this.reduced,
  }) : super(keepScrollOffset: false);
  final bool Function() reduced;

  void glide(double target, {required bool animate, required bool wheel}) {
    final end = target.clamp(minScrollExtent, maxScrollExtent);
    final previous = activity;
    if (!animate) {
      if ((pixels - end).abs() > .1 || previous is _ScoreGlide) jumpTo(end);
      return;
    }
    if (previous is _ScoreGlide &&
        previous.target == end &&
        previous.wheel == wheel) {
      return;
    }
    final distance = end - pixels;
    if (distance.abs() < .1) {
      jumpTo(end);
      return;
    }
    final speed = previous?.velocity ?? 0;
    final inherited = speed.sign == distance.sign
        ? speed.clamp(-distance.abs() * 14, distance.abs() * 14)
        : 0.0;
    final spring = SpringDescription.withDurationAndBounce(
      duration: Duration(milliseconds: wheel ? 185 : 425),
      bounce: 0,
    );
    beginActivity(
      _ScoreGlide(
        this,
        ScrollSpringSimulation(
          spring,
          pixels,
          end,
          inherited,
          tolerance: const Tolerance(distance: .18, velocity: 2),
        ),
        context.vsync,
        end,
        wheel,
      ),
    );
  }

  @override
  void pointerScroll(double delta) {
    if (reduced() || delta == 0) {
      super.pointerScroll(delta);
      return;
    }
    final previous = activity;
    final pending = previous is _ScoreGlide && previous.wheel
        ? previous.target
        : pixels;
    final base = (pending - pixels) * delta < 0 ? pixels : pending;
    glide(base + delta, animate: true, wheel: true);
  }
}
