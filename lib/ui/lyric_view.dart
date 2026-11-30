import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/controller.dart';
import '../studio/lyrics.dart';
import 'design.dart';

class LyricView extends StatefulWidget {
  const LyricView({super.key, required this.lines, required this.studio});
  final List<LyricLine> lines;
  final StudioController studio;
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
  });
  final List<LyricLine> lines;
  final int active;
  final ValueChanged<int>? onSeek;
  final bool compact;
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
        final score = SingleChildScrollView(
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
                      final text = Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: widget.compact ? 8 : 16,
                          vertical: widget.compact ? 10 : 12,
                        ),
                        child: AnimatedDefaultTextStyle(
                          duration: motionTime(context, 220),
                          curve: stateEase,
                          style: type(
                            widget.compact ? 21 : 20,
                            color: selected
                                ? (widget.compact ? colors.ink : colors.accent)
                                : colors.muted,
                            weight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            height: 1.4,
                          ),
                          child: widget.compact
                              ? AnimatedScale(
                                  scale: selected || quiet(context) ? 1 : .89,
                                  alignment: Alignment.centerLeft,
                                  duration: motionTime(context, 250),
                                  curve: cleanEase,
                                  child: Text(line.text),
                                )
                              : Text(line.text),
                        ),
                      );
                      return widget.onSeek == null || line.time == null
                          ? text
                          : SpringTap(
                              key: ValueKey('lyric-$index'),
                              label: line.text,
                              selected: selected,
                              hint: false,
                              onTap: () => widget.onSeek!(index),
                              child: text,
                            );
                    },
                  ),
                ),
            ],
          ),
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
