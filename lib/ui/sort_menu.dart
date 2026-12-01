import 'package:cupertino_ui/cupertino_ui.dart';

import 'glass_popover.dart';

Future<(T, bool)?> chooseSort<T>(
  BuildContext context,
  Rect anchor, {
  required String title,
  required T field,
  required bool descending,
  required Map<T, String> labels,
}) => glassPopover<(T, bool)>(
  context,
  anchor,
  title: title,
  builder: (panel) => Column(
    children: [
      for (final option in labels.entries)
        MenuLine(
          option.value,
          CupertinoIcons.list_bullet,
          () => Navigator.pop(panel, (option.key, descending)),
          selected: field == option.key,
        ),
      const SizedBox(height: 8),
      for (final reverse in [false, true])
        MenuLine(
          reverse ? '倒序' : '正序',
          reverse ? CupertinoIcons.sort_down : CupertinoIcons.sort_up,
          () => Navigator.pop(panel, (field, reverse)),
          selected: descending == reverse,
        ),
    ],
  ),
);
