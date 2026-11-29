import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import 'design.dart';

const windowChannel = MethodChannel('aonia/window');

class WindowChrome extends StatefulWidget {
  const WindowChrome({super.key, required this.child});
  final Widget child;
  @override
  State<WindowChrome> createState() => _WindowChromeState();
}

class _WindowChromeState extends State<WindowChrome>
    with WidgetsBindingObserver {
  bool available = false, maximized = false, fullscreen = false;
  @override
  void initState() {
    super.initState();
    if (Platform.isWindows) {
      WidgetsBinding.instance.addObserver(this);
      refresh();
    }
  }

  Future<void> refresh() async {
    try {
      final state = await windowChannel.invokeMethod<int>('state');
      if (mounted &&
          state != null &&
          (!available ||
              maximized != (state == 1) ||
              fullscreen != (state == 2))) {
        setState(() {
          available = true;
          maximized = state == 1;
          fullscreen = state == 2;
        });
      }
    } on MissingPluginException {
      return;
    }
  }

  @override
  void didChangeMetrics() => refresh();
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    return ColoredBox(
      color: colors.paper,
      child: Column(
        children: [
          AnimatedContainer(
            duration: motionTime(context, 180),
            curve: cleanEase,
            clipBehavior: Clip.hardEdge,
            decoration: const BoxDecoration(),
            height: available && !fullscreen ? 36 : 0,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) => windowChannel.invokeMethod('drag'),
                    onDoubleTap: () => windowChannel.invokeMethod('maximize'),
                    child: const SizedBox.expand(),
                  ),
                ),
                for (final tool in [
                  ('最小化', CupertinoIcons.minus, 'minimize'),
                  (
                    maximized ? '还原' : '最大化',
                    maximized
                        ? CupertinoIcons.square_on_square
                        : CupertinoIcons.square,
                    'maximize',
                  ),
                  ('关闭窗口', CupertinoIcons.xmark, 'close'),
                ])
                  RoundTool(
                    hint: false,
                    label: tool.$1,
                    icon: tool.$2,
                    iconSize: 14,
                    size: 34,
                    onTap: () => windowChannel.invokeMethod(tool.$3),
                  ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Expanded(key: const ValueKey('window-content'), child: widget.child),
        ],
      ),
    );
  }
}
