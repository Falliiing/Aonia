import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/controller.dart';
import 'design.dart';
import 'glass_popover.dart';

Future<void> openQueuePopover(
  BuildContext button,
  Rect anchor,
  StudioController studio,
) => glassPopover<void>(
  button,
  anchor,
  title: '播放队列',
  showTitle: false,
  scrollContent: false,
  width: 332,
  builder: (context) => ListenableBuilder(
    listenable: studio,
    builder: (context, _) {
      final queue = studio.queue;
      final lineHeight = MediaQuery.textScalerOf(context).scale(15) * 2.5 + 24;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10, bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '播放队列 · ${queue.length}',
                    style: type(15, weight: FontWeight.w700),
                  ),
                ),
                QueueModeButton(studio),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              key: const ValueKey('queue-popover-list'),
              primary: false,
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemExtent: lineHeight,
              itemCount: queue.length,
              itemBuilder: (_, index) {
                final track = queue[index];
                final current = track.id == studio.current?.id;
                return MenuLine(
                  track.title,
                  current ? CupertinoIcons.waveform : CupertinoIcons.music_note,
                  () {
                    Navigator.pop(context);
                    studio.play(track, queue);
                  },
                  key: ValueKey('queue-entry-${track.id}'),
                  selected: current,
                );
              },
            ),
          ),
        ],
      );
    },
  ),
);

IconData modeIcon(QueueMode mode) => switch (mode) {
  QueueMode.sequential => CupertinoIcons.list_bullet,
  QueueMode.repeatOne => CupertinoIcons.repeat_1,
  QueueMode.repeatAll => CupertinoIcons.repeat,
  QueueMode.shuffle => CupertinoIcons.shuffle,
};

class QueueModeButton extends StatelessWidget {
  const QueueModeButton(this.studio, {super.key});
  final StudioController studio;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: studio,
    builder: (button, _) => RoundTool(
      key: const ValueKey('queue-mode'),
      size: 38,
      iconSize: 19,
      label: studio.privateFm ? '私人 FM · 连续推荐' : '播放方式：${studio.mode.label}',
      icon: studio.privateFm
          ? CupertinoIcons.heart_fill
          : modeIcon(studio.mode),
      color: palette(context).accent,
      onTap: studio.privateFm
          ? null
          : () async {
              final mode = await glassPopover<QueueMode>(
                button,
                anchorRect(button),
                title: '播放方式',
                width: 212,
                builder: (context) => Column(
                  children: [
                    for (final mode in QueueMode.values)
                      MenuLine(
                        mode.label,
                        modeIcon(mode),
                        () => Navigator.pop(context, mode),
                        selected: mode == studio.mode,
                      ),
                  ],
                ),
              );
              if (mode != null) studio.setMode(mode);
            },
    ),
  );
}
