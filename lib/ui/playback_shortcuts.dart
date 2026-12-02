import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

class PlaybackShortcuts extends StatelessWidget {
  const PlaybackShortcuts({
    super.key,
    required this.toggle,
    required this.child,
  });

  final bool Function() toggle;
  final Widget child;

  static const _space = SingleActivator(
    LogicalKeyboardKey.space,
    includeRepeats: false,
  );

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (!_space.accepts(event, HardwareKeyboard.instance)) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused != null &&
        (focused.findAncestorWidgetOfExactType<EditableText>() != null ||
            Actions.handler<ActivateIntent>(focused, const ActivateIntent()) !=
                null)) {
      return KeyEventResult.ignored;
    }
    return toggle() ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(canRequestFocus: false, onKeyEvent: _key, child: child);
}
