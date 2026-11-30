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
  final scroll = ScrollController();
  int active = -1, sequence = 0;
  late final anchors = List.generate(widget.lines.length, (_) => GlobalKey());
  @override
  void initState() {
    super.initState();
    widget.studio.timeline.addListener(sync);
    sync();
  }

  void sync() {
    final index = activeLyric(
      widget.lines,
      widget.studio.timeline.value.position,
    );
    if (index == active) return;
    setState(() => active = index);
    final serial = ++sequence;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || serial != sequence || index < 0 || !scroll.hasClients) {
        return;
      }
      final target = anchors[index].currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: .43,
          duration: motionTime(context, 300),
          curve: cleanEase,
        );
      }
    });
  }

  @override
  void dispose() {
    widget.studio.timeline.removeListener(sync);
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        key: const ValueKey('lyrics-lines'),
        controller: scroll,
        padding: EdgeInsets.symmetric(
          horizontal: 10,
          vertical: box.maxHeight * .34,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, line) in widget.lines.indexed)
              KeyedSubtree(
                key: anchors[index],
                child: line.time == null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(line.text, style: type(18)),
                      )
                    : SpringTap(
                        key: ValueKey('lyric-$index'),
                        hint: false,
                        label: line.text,
                        selected: active == index,
                        onTap: () => widget.studio.seek(line.time!),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: AnimatedDefaultTextStyle(
                            duration: motionTime(context, 230),
                            curve: stateEase,
                            style: type(
                              20,
                              color: active == index
                                  ? colors.accent
                                  : colors.muted,
                              weight: active == index
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              height: 1.4,
                            ),
                            child: Text(line.text),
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
