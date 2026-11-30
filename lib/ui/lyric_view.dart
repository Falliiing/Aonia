import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/controller.dart';
import '../studio/lyrics.dart';
import 'design.dart';

class LyricView extends StatefulWidget {
  const LyricView({
    super.key,
    required this.lines,
    required this.studio,
    this.textHitOnly = false,
  });
  final List<LyricLine> lines;
  final StudioController studio;
  final bool textHitOnly;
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
  });
  final List<LyricLine> lines;
  final int active;
  final ValueChanged<int>? onSeek;
  final bool compact, textHitOnly;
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

  void centerLine({bool animate = true}) {
    final serial = ++revision, index = widget.active;
    if (index < 0 || index >= anchors.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || serial != revision || !scroll.hasClients) return;
      final target = anchors[index].currentContext?.findRenderObject();
      if (target == null || !target.attached) return;
      scroll.position.ensureVisible(
        target,
        alignment: .43,
        duration: animate ? motionTime(context, 290) : Duration.zero,
        curve: cleanEase,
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
                      final canSeek =
                          line.time != null && widget.onSeek != null;
                      void seek() {
                        if (canSeek) widget.onSeek!(index);
                      }

                      final words = Text(line.text);
                      final text = Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.compact ? 7 : 5,
                          vertical: widget.compact ? 9 : 10,
                        ),
                        child: TweenAnimationBuilder<double>(
                          duration: motionTime(context, 240),
                          curve: cleanEase,
                          tween: Tween(end: selected ? 1 : 0),
                          builder: (context, emphasis, child) =>
                              Transform.translate(
                                offset: Offset(
                                  (widget.compact ? 4 : 11) * (1 - emphasis),
                                  0,
                                ),
                                child: Transform.scale(
                                  scale: .82 + .18 * emphasis,
                                  alignment: Alignment.centerLeft,
                                  child: child,
                                ),
                              ),
                          child: AnimatedDefaultTextStyle(
                            duration: motionTime(context, 220),
                            curve: stateEase,
                            style: type(
                              widget.compact ? 23 : 25,
                              color: selected
                                  ? (widget.compact
                                        ? colors.ink
                                        : colors.accent)
                                  : colors.muted,
                              weight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              height: 1.4,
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
        final score = ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: scrollView,
        );
        if (!widget.compact || colors.high) return score;
        return ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x00ffffff),
              Color(0xf2ffffff),
              white,
              white,
              Color(0xf2ffffff),
              Color(0x00ffffff),
            ],
            stops: [0, .10, .22, .78, .90, 1],
          ).createShader(bounds),
          child: score,
        );
      },
    );
  }
}
