part of 'sheets.dart';

class _DesktopPlayerSheet extends StatelessWidget {
  const _DesktopPlayerSheet({
    required this.idle,
    required this.cover,
    required this.title,
    required this.artist,
    required this.header,
    required this.tools,
    required this.score,
    required this.progress,
    required this.transport,
    this.resize,
  });
  final bool idle;
  final Widget cover, title, artist, header, tools, score, progress, transport;
  final Widget? resize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      final size = area.biggest, width = size.width, height = size.height;
      final spread = width >= 650 && height >= 408;
      final margin = spread ? 28.0 : 18.0;
      final headerHeight = 75.0;
      final railHeight = 116 + MediaQuery.textScalerOf(context).scale(14);
      final scaler = MediaQuery.textScalerOf(context);
      final titleHeight = scaler.scale(22) * 1.25 + 2;
      final bylineHeight = math.max(
        scaler.scale(13) * 1.25 + 8,
        idle ? 28.0 : 44.0,
      );
      final metaHeight = titleHeight + bylineHeight;
      final column = spread
          ? (width * .37).clamp(210.0, 355.0)
          : width - 2 * margin;
      final edge = spread
          ? math.max(
              60.0,
              math.min(
                column,
                height -
                    (idle ? 50 : headerHeight + railHeight + 12) -
                    metaHeight,
              ),
            )
          : (idle ? 78.0 : 58.0);
      final recordTop = spread
          ? (idle
                ? (height - edge - metaHeight - 15) / 2
                : headerHeight +
                      math.max(
                        0,
                        (height -
                                headerHeight -
                                railHeight -
                                12 -
                                metaHeight -
                                edge) /
                            2,
                      ))
          : idle
          ? 19.0
          : headerHeight;
      final art = Rect.fromLTWH(
        spread ? margin + (column - edge) / 2 : margin,
        recordTop,
        edge,
        edge,
      );
      final metaLeft = spread ? margin : art.right + 12;
      final metaRight = spread ? margin + column : width - margin;
      final metaTop = spread ? art.bottom + 6 : art.top;
      const toolsWidth = 128.0;
      final bylineTop = metaTop + titleHeight;
      final pageLeft = spread ? margin + column + 20 : margin;
      final readingTop = spread
          ? (idle ? 20.0 : headerHeight)
          : math.max(art.bottom, bylineTop + bylineHeight) + 6;
      final reading = Rect.fromLTRB(
        pageLeft,
        readingTop,
        width - margin,
        math.max(readingTop, height - (spread || idle ? 18 : railHeight)),
      );
      final rail = Rect.fromLTWH(
        margin,
        height - railHeight,
        column,
        railHeight - 2,
      );

      Widget cell(String name, Rect rect, Widget child) =>
          AnimatedPositioned.fromRect(
            key: ValueKey(name),
            rect: rect,
            duration: motionTime(context, 380),
            curve: stateEase,
            child: child,
          );
      Widget show(
        Widget child,
        bool visible, {
        Offset away = const Offset(0, .13),
      }) => IgnorePointer(
        ignoring: !visible,
        child: ExcludeSemantics(
          excluding: !visible,
          child: ExcludeFocus(
            excluding: !visible,
            child: AnimatedSlide(
              offset: visible ? Offset.zero : away,
              duration: motionTime(context, 260),
              curve: cleanEase,
              child: AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: motionTime(context, 200),
                child: child,
              ),
            ),
          ),
        ),
      );
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          cell('desk-art', art, RepaintBoundary(child: cover)),
          cell(
            'desk-title',
            Rect.fromLTRB(metaLeft, metaTop, metaRight, bylineTop),
            Align(alignment: Alignment.centerLeft, child: title),
          ),
          cell(
            'desk-byline',
            Rect.fromLTRB(
              metaLeft,
              bylineTop,
              math.max(metaLeft, metaRight - (idle ? 0 : toolsWidth + 4)),
              bylineTop + bylineHeight,
            ),
            Align(alignment: Alignment.centerLeft, child: artist),
          ),
          cell(
            'desk-tools',
            Rect.fromLTWH(
              metaRight - toolsWidth,
              bylineTop + (bylineHeight - 44) / 2,
              toolsWidth,
              44,
            ),
            show(tools, !idle),
          ),
          cell('desk-reading', reading, score),
          cell(
            'desk-header',
            Rect.fromLTWH(0, 0, width, headerHeight),
            show(header, !idle, away: const Offset(0, -.2)),
          ),
          cell(
            'desk-rail',
            rail,
            show(
              Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(child: progress),
                  transport,
                  const SizedBox(height: 6),
                ],
              ),
              !idle,
            ),
          ),
          if (resize != null)
            Positioned(left: 8, bottom: 8, child: show(resize!, !idle)),
        ],
      );
    },
  );
}
