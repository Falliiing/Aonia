import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

const paper = Color(0xfff8f9f5),
    ink = Color(0xff182921),
    muted = Color(0xff56665d),
    line = Color(0xffdce1d8),
    acid = Color(0xffdcf79a),
    pine = Color(0xff254f44);
const cleanEase = Cubic(.23, 1, .32, 1);
bool quiet(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);
Duration motionTime(BuildContext context, [int millis = 200]) =>
    quiet(context) ? Duration.zero : Duration(milliseconds: millis);
TextStyle type(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w500,
  double height = 1.25,
}) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: height,
  letterSpacing: 0,
);
TextStyle mono(double size, {Color color = muted}) => TextStyle(
  fontFamily: 'Consolas',
  fontFamilyFallback: const ['Menlo', 'monospace', 'Microsoft YaHei'],
  fontSize: size,
  fontWeight: FontWeight.w500,
  color: color,
  height: 1.3,
  letterSpacing: 0,
);

Widget softSwap(
  BuildContext context, {
  required Widget child,
  int millis = 180,
  bool lift = false,
  Alignment alignment = Alignment.center,
}) {
  final reduce = quiet(context);
  return AnimatedSwitcher(
    duration: motionTime(context, millis),
    reverseDuration: motionTime(context, 120),
    switchInCurve: cleanEase,
    switchOutCurve: Curves.linear,
    layoutBuilder: (current, previous) => Stack(
      alignment: alignment,
      children: [
        for (final old in previous)
          ExcludeSemantics(child: IgnorePointer(child: old)),
        ?current,
      ],
    ),
    transitionBuilder: (item, animation) {
      final faded = FadeTransition(opacity: animation, child: item);
      return lift && !reduce
          ? SlideTransition(
              position: Tween(
                begin: const Offset(0, .035),
                end: Offset.zero,
              ).animate(animation),
              child: faded,
            )
          : faded;
    },
    child: child,
  );
}

class SpringTap extends StatefulWidget {
  const SpringTap({
    super.key,
    required this.label,
    required this.child,
    required this.onTap,
    this.radius = 8,
    this.selected,
    this.hint = true,
  });
  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final bool? selected;
  final bool hint;
  @override
  State<SpringTap> createState() => _SpringTapState();
}

class _SpringTapState extends State<SpringTap>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  int? _pointer;
  Offset _origin = Offset.zero;
  void _press(bool pressed) {
    if (quiet(context) || widget.onTap == null) {
      _scale.value = 1;
      return;
    }
    final target = pressed ? .97 : 1.0;
    final spring = SpringDescription.withDurationAndBounce(
      duration: Duration(milliseconds: pressed ? 135 : 260),
      bounce: pressed ? 0 : .18,
    );
    _scale.animateWith(
      SpringSimulation(
        spring,
        _scale.value,
        target,
        _scale.velocity,
        snapToEnd: true,
      ),
    );
  }

  void _release(int pointer) {
    if (_pointer != pointer) return;
    _pointer = null;
    _press(false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (quiet(context) && (_scale.isAnimating || _scale.value != 1)) {
      _scale.value = 1;
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = Semantics(
      button: true,
      label: widget.label,
      enabled: widget.onTap != null,
      selected: widget.selected,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: ScaleTransition(
        scale: _scale,
        child: Material(
          type: MaterialType.transparency,
          child: Listener(
            onPointerDown: (event) {
              if (_pointer != null ||
                  event.buttons != kPrimaryButton ||
                  widget.onTap == null) {
                return;
              }
              _origin = event.position;
              _pointer = event.pointer;
              _press(true);
            },
            onPointerMove: (event) {
              if ((event.position - _origin).distance > kTouchSlop) {
                _release(event.pointer);
              }
            },
            onPointerCancel: (event) => _release(event.pointer),
            onPointerUp: (event) => _release(event.pointer),
            child: InkWell(
              borderRadius: BorderRadius.circular(widget.radius),
              onTap: widget.onTap,
              highlightColor: Colors.transparent,
              hoverColor: ink.withValues(alpha: .06),
              focusColor: pine.withValues(alpha: .16),
              splashFactory: NoSplash.splashFactory,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
    return widget.hint
        ? Tooltip(
            message: widget.label,
            excludeFromSemantics: true,
            child: content,
          )
        : content;
  }
}

class RoundTool extends StatelessWidget {
  const RoundTool({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.fill = Colors.transparent,
    this.color = ink,
    this.size = 44,
    this.iconSize = 22,
    this.selected,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color fill, color;
  final double size, iconSize;
  final bool? selected;
  @override
  Widget build(BuildContext context) => SpringTap(
    label: label,
    onTap: onTap,
    radius: 100,
    selected: selected,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
      child: softSwap(
        context,
        child: Icon(
          icon,
          key: ValueKey(icon),
          size: iconSize,
          color: onTap == null ? muted.withValues(alpha: .55) : color,
        ),
      ),
    ),
  );
}

class SmallLabel extends StatelessWidget {
  const SmallLabel(this.text, {super.key, this.color = muted});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: mono(11, color: color),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}
