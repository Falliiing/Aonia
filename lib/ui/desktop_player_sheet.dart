part of 'sheets.dart';

class _DesktopPlayerSheet extends StatelessWidget {
  const _DesktopPlayerSheet({
    required this.idle,
    required this.cover,
    required this.identity,
    required this.header,
    required this.selector,
    required this.tools,
    required this.score,
    required this.queue,
    required this.showQueue,
    required this.progress,
    required this.transport,
    this.resize,
  });
  final bool idle, showQueue;
  final Widget cover,
      identity,
      header,
      selector,
      tools,
      score,
      queue,
      progress,
      transport;
  final Widget? resize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      final size = area.biggest, width = size.width, height = size.height;
      final spread = width >= 650 && height >= 408;
      final margin = spread ? 28.0 : 18.0;
      final headerHeight = 75.0;
      final railHeight = 116 + MediaQuery.textScalerOf(context).scale(14);
      final metaHeight = MediaQuery.textScalerOf(context).scale(48) + 10;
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
      final meta = spread
          ? Rect.fromLTWH(art.left, art.bottom + 8, column, metaHeight)
          : Rect.fromLTRB(art.right + 14, art.top, width - margin, art.bottom);
      final pageLeft = spread ? margin + column + 20 : margin;
      final tabTop = spread ? headerHeight : art.bottom + 3;
      final reading = Rect.fromLTRB(
        pageLeft,
        idle ? (spread ? 20 : art.bottom + 15) : tabTop + 48,
        width - margin,
        math.max(
          idle ? 0 : tabTop + 48,
          height - (spread || idle ? 18 : railHeight),
        ),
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
      final readingQueue = showQueue && !idle;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          cell('desk-art', art, RepaintBoundary(child: cover)),
          cell(
            'desk-identity',
            meta,
            Align(alignment: Alignment.centerLeft, child: identity),
          ),
          cell(
            'desk-reading',
            reading,
            Stack(
              fit: StackFit.expand,
              children: [
                show(score, !readingQueue, away: const Offset(-.025, 0)),
                if (showQueue)
                  show(queue, readingQueue, away: const Offset(.025, 0)),
              ],
            ),
          ),
          cell(
            'desk-header',
            Rect.fromLTWH(0, 0, width, headerHeight),
            show(header, !idle, away: const Offset(0, -.2)),
          ),
          cell(
            'desk-tabs',
            Rect.fromLTRB(pageLeft, tabTop, width - margin, tabTop + 46),
            show(
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(fit: BoxFit.scaleDown, child: selector),
                    ),
                  ),
                  tools,
                ],
              ),
              !idle,
            ),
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
