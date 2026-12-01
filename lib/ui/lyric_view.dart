import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../studio/controller.dart';
import '../studio/lyrics.dart';
import 'design.dart';

class LyricView extends StatefulWidget {
  const LyricView({
    super.key,
    required this.lines,
    required this.studio,
    this.textHitOnly = false,
    this.spacious = false,
    this.compact = false,
    this.centered = false,
  });
  final List<LyricLine> lines;
  final StudioController studio;
  final bool textHitOnly, spacious, compact, centered;
  @override
  State<LyricView> createState() => _LyricViewState();
}

class _LyricViewState extends State<LyricView> {
  int active = -1;
  @override
  void initState() {
    super.initState();
    widget.studio.timeline.addListener(sync);
    active = activeLyric(widget.lines, widget.studio.timeline.value.position);
  }

  void sync() {
    final next = activeLyric(
      widget.lines,
      widget.studio.timeline.value.position,
    );
    if (next != active) setState(() => active = next);
  }

  @override
  void didUpdateWidget(LyricView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.studio != oldWidget.studio) {
      oldWidget.studio.timeline.removeListener(sync);
      widget.studio.timeline.addListener(sync);
    }
    active = activeLyric(widget.lines, widget.studio.timeline.value.position);
  }

  @override
  void dispose() {
    widget.studio.timeline.removeListener(sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SyncedLyrics(
    lines: widget.lines,
    active: active,
    textHitOnly: widget.textHitOnly,
    spacious: widget.spacious,
    compact: widget.compact,
    centered: widget.centered,
    onSeek: (index) => widget.studio.seek(widget.lines[index].time!),
  );
}

class SyncedLyrics extends StatefulWidget {
  const SyncedLyrics({
    super.key,
    required this.lines,
    required this.active,
    this.onSeek,
    this.compact = false,
    this.textHitOnly = false,
    this.spacious = false,
    this.centered = false,
  });
  final List<LyricLine> lines;
  final int active;
  final ValueChanged<int>? onSeek;
  final bool compact, textHitOnly, spacious, centered;
  @override
  State<SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends State<SyncedLyrics> {
  final scroll = ScrollController();
  late List<GlobalKey> anchors = List.generate(
    widget.lines.length,
    (_) => GlobalKey(),
  );
  Size? viewport;
  int revision = 0;
  bool browsing = false;
  Timer? idle;
  final pointers = <int>{};

  void scheduleFollow() {
    idle?.cancel();
    if (!browsing ||
        pointers.isNotEmpty ||
        !scroll.hasClients ||
        scroll.position.isScrollingNotifier.value) {
      return;
    }
    idle = Timer(const Duration(seconds: 2), follow);
  }

  void browse() {
    if (!scroll.hasClients || scroll.position.maxScrollExtent <= 0) {
      return;
    }
    if (!browsing) {
      revision++;
      setState(() => browsing = true);
    }
    scheduleFollow();
  }

  void follow() {
    idle?.cancel();
    if (!mounted || !browsing) return;
    setState(() => browsing = false);
    centerLine();
  }

  void centerLine({bool animate = true}) {
    final serial = ++revision, index = widget.active;
    if (browsing || index < 0 || index >= anchors.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || serial != revision || !scroll.hasClients) return;
      final target = anchors[index].currentContext?.findRenderObject();
      if (target == null || !target.attached) return;
      scroll.position.ensureVisible(
        target,
        alignment: .43,
        duration: animate
            ? motionTime(context, widget.spacious ? 530 : 390)
            : Duration.zero,
        curve: const Cubic(.22, .72, .19, 1),
      );
    });
  }

  @override
  void didUpdateWidget(SyncedLyrics oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (anchors.length != widget.lines.length) {
      anchors = List.generate(widget.lines.length, (_) => GlobalKey());
      centerLine(animate: false);
    } else if (widget.active != oldWidget.active) {
      centerLine();
    }
  }

  @override
  void dispose() {
    idle?.cancel();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    return LayoutBuilder(
      builder: (context, box) {
        if (viewport != box.biggest) {
          viewport = box.biggest;
          centerLine(animate: false);
        }
        final scrollView = SingleChildScrollView(
          key: const ValueKey('lyrics-lines'),
          controller: scroll,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 2 : 10,
            vertical: box.maxHeight * .42,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, line) in widget.lines.indexed)
                KeyedSubtree(
                  key: anchors[index],
                  child: Builder(
                    builder: (context) {
                      final selected = widget.active == index;
                      final distance =
                          colors.high || browsing || widget.active < 0
                          ? 0.0
                          : (widget.active - index)
                                .abs()
                                .clamp(0, 5)
                                .toDouble();
                      final canSeek =
                          line.time != null && widget.onSeek != null;
                      void seek() {
                        if (canSeek) widget.onSeek!(index);
                      }

                      final words = TweenAnimationBuilder<double>(
                        tween: Tween(end: distance),
                        curve: cleanEase,
                        duration: motionTime(context, 350),
                        builder: (_, depth, child) {
                          final sigma =
                              depth * depth * (widget.compact ? .19 : .28);
                          return Opacity(
                            opacity: 1 - .93 * (depth / 5),
                            child: ImageFiltered(
                              enabled: sigma > .01,
                              imageFilter: ImageFilter.blur(
                                sigmaX: sigma,
                                sigmaY: sigma,
                              ),
                              child: child,
                            ),
                          );
                        },
                        child: Text(
                          line.text,
                          textAlign: widget.centered
                              ? TextAlign.center
                              : TextAlign.start,
                        ),
                      );
                      final text = Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.compact ? 7 : 5,
                          vertical: widget.compact
                              ? 6
                              : widget.spacious
                              ? 20
                              : 10,
                        ),
                        child: TweenAnimationBuilder<double>(
                          duration: motionTime(context, 240),
                          curve: cleanEase,
                          tween: Tween(end: selected ? 1 : 0),
                          builder: (context, emphasis, child) =>
                              Transform.translate(
                                offset: Offset(
                                  (widget.centered
                                          ? 0
                                          : widget.compact
                                          ? 4
                                          : 11) *
                                      (1 - emphasis),
                                  0,
                                ),
                                child: Transform.scale(
                                  scale: .82 + .18 * emphasis,
                                  alignment: widget.centered
                                      ? Alignment.center
                                      : Alignment.centerLeft,
                                  child: child,
                                ),
                              ),
                          child: AnimatedDefaultTextStyle(
                            duration: motionTime(context, 220),
                            curve: stateEase,
                            style:
                                type(
                                  widget.compact
                                      ? 23
                                      : widget.spacious
                                      ? 35
                                      : 28,
                                  color: selected
                                      ? colors.lyricInk
                                      : colors.muted,
                                  weight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  height: widget.compact ? 1.22 : 1.4,
                                ).copyWith(
                                  shadows: [
                                    Shadow(
                                      color: colors.accent.withValues(
                                        alpha: selected && !colors.high
                                            ? .32
                                            : 0,
                                      ),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                            child: widget.textHitOnly
                                ? Align(
                                    alignment: Alignment.centerLeft,
                                    child: Semantics(
                                      key: ValueKey('lyric-$index'),
                                      button: canSeek,
                                      selected: selected,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: seek,
                                        onLongPress: canSeek ? seek : null,
                                        child: words,
                                      ),
                                    ),
                                  )
                                : words,
                          ),
                        ),
                      );
                      if (widget.textHitOnly || !canSeek) {
                        return text;
                      }
                      return SpringTap(
                        key: ValueKey('lyric-$index'),
                        label: line.text,
                        selected: selected,
                        hint: false,
                        hoverTint: false,
                        onTap: () => widget.onSeek!(index),
                        child: text,
                      );
                    },
                  ),
                ),
            ],
          ),
        );
        final behavior = ScrollConfiguration.of(context);
        final score = Listener(
          onPointerDown: (event) {
            pointers.add(event.pointer);
            idle?.cancel();
          },
          onPointerUp: (event) {
            pointers.remove(event.pointer);
            scheduleFollow();
          },
          onPointerCancel: (event) {
            pointers.remove(event.pointer);
            scheduleFollow();
          },
          onPointerSignal: (event) {
            if (event is PointerScrollEvent && event.scrollDelta.dy != 0) {
              browse();
            }
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (event) {
              if (event.depth == 0 &&
                  browsing &&
                  event is ScrollEndNotification) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) scheduleFollow();
                });
              }
              if (event.depth == 0 &&
                  (event is ScrollStartNotification &&
                          event.dragDetails != null ||
                      event is UserScrollNotification &&
                          event.direction != ScrollDirection.idle)) {
                browse();
              }
              return false;
            },
            child: ScrollConfiguration(
              behavior: behavior.copyWith(
                scrollbars: false,
                dragDevices: {...behavior.dragDevices, PointerDeviceKind.mouse},
              ),
              child: scrollView,
            ),
          ),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            score,
            Positioned(
              right: 6,
              bottom: 4,
              child: reveal(
                context,
                browsing && widget.active >= 0
                    ? RoundTool(
                        key: const ValueKey('lyrics-follow'),
                        label: '回到当前歌词',
                        icon: CupertinoIcons.scope,
                        size: 40,
                        fill: colors.surface,
                        color: colors.accent,
                        onTap: follow,
                      )
                    : null,
              ),
            ),
          ],
        );
      },
    );
  }
}
