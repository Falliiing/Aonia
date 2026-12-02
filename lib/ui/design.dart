import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'appearance.dart';

part 'glass_controls.dart';

const cleanEase = Cubic(.23, 1, .32, 1);
const stateEase = Curves.easeInOutSine;
const stateDuration = 220;
const clear = Color(0x00000000), white = Color(0xffffffff);
const systemFallback = [
  'PingFang SC',
  'Microsoft YaHei',
  'Noto Sans CJK SC',
  'Apple Color Emoji',
  'Segoe UI Emoji',
  'Noto Color Emoji',
];
String get systemFace => switch (defaultTargetPlatform) {
  TargetPlatform.iOS || TargetPlatform.macOS => 'CupertinoSystemText',
  TargetPlatform.windows => 'Microsoft YaHei',
  TargetPlatform.android => 'Roboto',
  _ => 'sans-serif',
};

class StudioPalette {
  const StudioPalette(
    this.dark,
    this.high, [
    this.tint = StudioTint.rose,
    this.rgb,
  ]);
  final int? rgb;
  final StudioTint tint;
  final bool dark, high;
  Color get paper => dark ? const Color(0xff151618) : const Color(0xfff6f6f7);
  Color get surface => dark ? const Color(0xff242529) : white;
  Color get ink => dark ? const Color(0xfff7f7f9) : const Color(0xff191b20);
  Color get muted => high
      ? ink
      : dark
      ? const Color(0xffb6b7c0)
      : const Color(0xff5d616b);
  Color get line => dark ? const Color(0xff45474e) : const Color(0xffd8dbe0);
  Color get fill => dark ? const Color(0xff303135) : const Color(0xffe9eaed);
  Color get rule => high ? line : ink.withValues(alpha: dark ? .10 : .075);
  Color get accent =>
      rgb == null ? (dark ? tint.dark : tint.light) : Color(0xff000000 | rgb!);
  Color get accentWash => Color.lerp(surface, accent, dark ? .19 : .12)!;
  Color get lyricInk {
    if (high) return ink;
    final background = paper.computeLuminance();
    for (final mix in [0.0, .25, .5, .75]) {
      final color = Color.lerp(accent, ink, mix)!;
      final light = color.computeLuminance();
      final ratio = light > background
          ? (light + .05) / (background + .05)
          : (background + .05) / (light + .05);
      if (ratio >= 4.5) return color;
    }
    return ink;
  }

  Color get error => dark ? const Color(0xffff8e89) : const Color(0xffb72825);
  LinearGradient get background => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.lerp(paper, accent, dark ? .055 : .032)!,
      Color.lerp(paper, surface, .34)!,
      Color.lerp(
        paper,
        dark ? const Color(0xff6a7472) : const Color(0xffa7bbc2),
        dark ? .085 : .19,
      )!,
    ],
    stops: const [0, .52, 1],
  );
}

class StudioScrollBehavior extends CupertinoScrollBehavior {
  const StudioScrollBehavior();
  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => switch (getPlatform(context)) {
    TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.macOS
        when axisDirectionToAxis(details.direction) == Axis.vertical =>
      CupertinoScrollbar(
        controller: details.controller,
        thickness: 3,
        thicknessWhileDragging: 8,
        radius: const Radius.circular(4),
        child: child,
      ),
    _ => child,
  };
}

StudioPalette palette(BuildContext context) => StudioPalette(
  CupertinoTheme.brightnessOf(context) == Brightness.dark,
  MediaQuery.highContrastOf(context),
  AppearanceScope.of(context)?.tint ?? StudioTint.rose,
  AppearanceScope.of(context)?.rgb,
);

bool quiet(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);
Duration motionTime(BuildContext context, [int millis = 200]) =>
    quiet(context) ? Duration.zero : Duration(milliseconds: millis);
double pageInset(double width) => width < 600 ? 16 : 32;
double dockClearance(bool hasPlayer) => hasPlayer ? 180 : 108;

TextStyle type(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w500,
  double height = 1.25,
}) => TextStyle(
  fontFamily: Appearance.activeFont ?? systemFace,
  fontFamilyFallback: systemFallback,
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: height,
  letterSpacing: 0,
);
TextStyle mono(double size, {Color? color}) => type(
  size,
  color: color,
).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

Widget softSwap(
  BuildContext context, {
  required Widget child,
  int millis = stateDuration,
  bool lift = false,
  Axis? sizeAxis,
  bool expand = false,
  Alignment alignment = Alignment.center,
}) {
  return AnimatedSwitcher(
    duration: motionTime(context, millis),
    reverseDuration: motionTime(context, millis),
    switchInCurve: stateEase,
    switchOutCurve: stateEase,
    layoutBuilder: (current, previous) => Stack(
      fit: expand ? StackFit.expand : StackFit.loose,
      alignment: alignment,
      children: [...previous, ?current].map((entry) {
        final leaving = entry != current;
        return ExcludeFocus(
          key: entry.key,
          excluding: leaving,
          child: ExcludeSemantics(
            excluding: leaving,
            child: IgnorePointer(ignoring: leaving, child: entry),
          ),
        );
      }).toList(),
    ),
    transitionBuilder: (item, animation) {
      final fade = FadeTransition(opacity: animation, child: item);
      if (sizeAxis != null) {
        return SizeTransition(
          axis: sizeAxis,
          alignment: alignment,
          sizeFactor: animation,
          child: fade,
        );
      }
      return lift && !quiet(context)
          ? SlideTransition(
              position: Tween(
                begin: const Offset(0, .035),
                end: Offset.zero,
              ).animate(animation),
              child: fade,
            )
          : fade;
    },
    child: child,
  );
}

Widget reveal(
  BuildContext context,
  Widget? child, {
  Axis axis = Axis.vertical,
}) => softSwap(
  context,
  alignment: Alignment.center,
  sizeAxis: axis,
  child: child ?? const SizedBox.shrink(),
);

Widget artworkFrame(
  BuildContext context,
  Widget pixels,
  int? frame,
  bool synchronous,
  Widget placeholder,
) {
  if (synchronous) return pixels;
  return softSwap(
    context,
    expand: true,
    child: frame == null
        ? placeholder
        : KeyedSubtree(key: const ValueKey('pixels'), child: pixels),
  );
}

class SpringTap extends StatefulWidget {
  const SpringTap({
    super.key,
    required this.label,
    required this.child,
    required this.onTap,
    this.radius = 22,
    this.selected,
    this.hint = true,
    this.hoverTint = true,
    this.focusNode,
  });
  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  final bool? selected;
  final bool hint;
  final FocusNode? focusNode;
  final bool hoverTint;
  @override
  State<SpringTap> createState() => _SpringTapState();
}

class _SpringTapState extends State<SpringTap>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(vsync: this, value: 1);
  bool _focus = false, _hover = false;
  int? _pointer;
  Offset _origin = Offset.zero;
  void _press(bool down) {
    if (quiet(context) || widget.onTap == null) {
      _scale.value = 1;
      return;
    }
    _scale.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: Duration(milliseconds: down ? 135 : 260),
          bounce: down ? 0 : .18,
        ),
        _scale.value,
        down ? .97 : 1,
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
    if (quiet(context) && _scale.value != 1) _scale.value = 1;
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context), enabled = widget.onTap != null;
    final content = Semantics(
      button: true,
      label: widget.label,
      selected: widget.selected,
      enabled: enabled,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focus = value),
        onShowHoverHighlight: (value) => setState(() => _hover = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: ScaleTransition(
          scale: _scale,
          child: AnimatedContainer(
            duration: motionTime(context, stateDuration),
            curve: stateEase,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(
                color: colors.accent.withValues(
                  alpha: _focus && enabled ? 1 : 0,
                ),
                width: 2,
              ),
              color: colors.ink.withValues(
                alpha: _hover && enabled && widget.hoverTint ? .055 : 0,
              ),
            ),
            child: Listener(
              onPointerDown: (event) {
                if (!enabled ||
                    _pointer != null ||
                    event.buttons != kPrimaryButton) {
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
              onPointerUp: (event) => _release(event.pointer),
              onPointerCancel: (event) => _release(event.pointer),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: widget.onTap,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
    if (!widget.hint) return content;
    return RawTooltip(
      ignorePointer: !enabled,
      semanticsTooltip: null,
      hoverDelay: const Duration(milliseconds: 550),
      tooltipBuilder: (context, animation) => !enabled
          ? const SizedBox.shrink()
          : FadeTransition(
              opacity: animation,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.ink,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Text(
                    widget.label,
                    style: type(13, color: colors.paper),
                  ),
                ),
              ),
            ),
      child: content,
    );
  }
}

class RoundTool extends StatelessWidget {
  const RoundTool({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.fill,
    this.color,
    this.size = 44,
    this.iconSize = 21,
    this.selected,
    this.hint = true,
    this.focusNode,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color? fill, color;
  final double size, iconSize;
  final bool? selected;
  final bool hint;
  final FocusNode? focusNode;
  @override
  Widget build(BuildContext context) => SpringTap(
    label: label,
    focusNode: focusNode,
    hint: hint,
    onTap: onTap,
    radius: 100,
    selected: selected,
    child: AnimatedContainer(
      duration: motionTime(context, stateDuration),
      curve: stateEase,
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
      child: TweenAnimationBuilder<Color?>(
        duration: motionTime(context, stateDuration),
        curve: stateEase,
        tween: ColorTween(
          end: onTap == null
              ? palette(context).muted.withValues(alpha: .56)
              : color ?? palette(context).ink,
        ),
        builder: (context, foreground, _) => softSwap(
          context,
          child: Icon(
            icon,
            key: ValueKey(icon),
            size: iconSize,
            color: foreground,
          ),
        ),
      ),
    ),
  );
}

class SmallLabel extends StatelessWidget {
  const SmallLabel(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: mono(13, color: color ?? palette(context).muted),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}

class ActionPill extends StatelessWidget {
  const ActionPill(
    this.title, {
    super.key,
    required this.onTap,
    this.icon,
    this.primary = false,
    this.selected,
  });
  final String title;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool primary;
  final bool? selected;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final foreground = onTap == null
        ? colors.muted
        : primary
        ? colors.paper
        : selected == true
        ? colors.accent
        : colors.ink;
    return SpringTap(
      label: title,
      selected: selected,
      hint: false,
      onTap: onTap,
      radius: 30,
      child: AnimatedContainer(
        duration: motionTime(context, stateDuration),
        curve: stateEase,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: onTap != null && primary
              ? colors.ink
              : selected == true
              ? colors.accentWash
              : colors.fill,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              TweenAnimationBuilder<Color?>(
                duration: motionTime(context, stateDuration),
                curve: stateEase,
                tween: ColorTween(end: foreground),
                builder: (context, color, _) => softSwap(
                  context,
                  child: Icon(
                    icon,
                    key: ValueKey(icon),
                    color: color,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: motionTime(context, stateDuration),
                curve: stateEase,
                style: type(14, color: foreground, weight: FontWeight.w600),
                child: softSwap(
                  context,
                  child: Text(
                    title,
                    key: ValueKey(title),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ModeSelector extends StatelessWidget {
  const ModeSelector(
    this.labels,
    this.index,
    this.onChanged, {
    super.key,
    this.enabled = true,
  });
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final scale = MediaQuery.textScalerOf(context);
    final radius = BorderRadius.circular(32);
    final width =
        labels.length *
        (36 +
            scale.scale(14) *
                labels
                    .map((label) => label.length)
                    .reduce((left, right) => left > right ? left : right));
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.fill.withValues(alpha: .68),
          borderRadius: radius,
          border: Border.all(color: colors.line.withValues(alpha: .56)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Stack(
            children: [
              if (index >= 0)
                Positioned.fill(
                  child: AnimatedAlign(
                    duration: motionTime(context, 250),
                    curve: cleanEase,
                    alignment: Alignment(
                      labels.length < 2
                          ? 0
                          : -1 + 2 * index / (labels.length - 1),
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / labels.length,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: radius,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              colors.surface,
                              Color.lerp(colors.surface, colors.fill, .24)!,
                            ],
                          ),
                          border: Border.all(
                            color: colors.high
                                ? colors.ink
                                : white.withValues(
                                    alpha: colors.dark ? .23 : .92,
                                  ),
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2209101c),
                              offset: Offset(0, 1),
                              blurRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  for (final (number, label) in labels.indexed)
                    Expanded(
                      child: SpringTap(
                        key: ValueKey('segment-$label'),
                        label: label,
                        hint: false,
                        selected: number == index,
                        onTap: enabled
                            ? () {
                                if (number != index) onChanged(number);
                              }
                            : null,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 38),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 5,
                            ),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: motionTime(context, stateDuration),
                                curve: stateEase,
                                style: type(
                                  14,
                                  color: number == index
                                      ? colors.ink
                                      : colors.muted,
                                  weight: FontWeight.w600,
                                ),
                                child: Text(label, textAlign: TextAlign.center),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StudioRow extends StatelessWidget {
  const StudioRow({
    super.key,
    required this.title,
    this.detail,
    this.detailWidget,
    this.leading,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String? detail;
  final Widget? leading, trailing, detailWidget;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final content = Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 13)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: type(16, color: colors.ink, weight: FontWeight.w600),
                ),
                if (detail != null && detail!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  detailWidget ??
                      Text(
                        detail!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type(13, color: colors.muted),
                      ),
                ],
              ],
            ),
          ),
          if (trailing != null || onTap != null) ...[
            const SizedBox(width: 6),
            trailing ??
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 15,
                  color: colors.muted,
                ),
          ],
        ],
      ),
    );
    return onTap == null
        ? content
        : SpringTap(
            label: [title, ?detail].join('，'),
            onTap: onTap,
            hint: false,
            child: content,
          );
  }
}

BoxDecoration fieldDecoration(BuildContext context) => BoxDecoration(
  color: palette(context).surface.withValues(alpha: .79),
  border: Border.all(color: palette(context).line.withValues(alpha: .82)),
  borderRadius: BorderRadius.circular(24),
);

class CopyText extends StatelessWidget {
  const CopyText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => SelectableRegion(
    selectionControls: cupertinoTextSelectionHandleControls,
    contextMenuBuilder: (context, state) =>
        CupertinoAdaptiveTextSelectionToolbar.buttonItems(
          buttonItems: state.contextMenuButtonItems,
          anchors: state.contextMenuAnchors,
        ),
    child: Text(text, style: style),
  );
}
