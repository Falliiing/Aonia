import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/controller.dart';
import 'design.dart';
import 'glass_popover.dart';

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
