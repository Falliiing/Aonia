import 'package:cupertino_ui/cupertino_ui.dart';

import 'design.dart';

class SearchHistoryView extends StatelessWidget {
  const SearchHistoryView({
    super.key,
    required this.items,
    required this.selected,
    required this.managing,
    required this.onManage,
    required this.onTap,
    required this.onDelete,
  });

  final List<String> items;
  final Set<String> selected;
  final bool managing;
  final VoidCallback onManage;
  final ValueChanged<String> onTap;
  final ValueChanged<Set<String>> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('搜索记录', style: type(16, weight: FontWeight.w600)),
            ActionPill(managing ? '完成' : '批量管理', onTap: onManage),
            if (managing)
              ActionPill(
                '删除所选（${selected.length}）',
                icon: CupertinoIcons.trash,
                onTap: selected.isEmpty
                    ? null
                    : () => onDelete(Set.of(selected)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 7,
          children: [
            for (final item in items)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: selected.contains(item)
                      ? colors.accentWash
                      : colors.fill,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: SpringTap(
                        key: ValueKey(('history-search', item)),
                        label: managing ? '选择 $item' : '搜索 $item',
                        selected: managing && selected.contains(item),
                        onTap: () => onTap(item),
                        hint: false,
                        radius: 26,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: 44,
                            maxWidth: 250,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: 1,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (managing) ...[
                                    Icon(
                                      selected.contains(item)
                                          ? CupertinoIcons
                                                .check_mark_circled_solid
                                          : CupertinoIcons.circle,
                                      size: 15,
                                      color: colors.accent,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Flexible(
                                    child: Text(
                                      item,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: type(14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!managing)
                      RoundTool(
                        key: ValueKey(('history-remove', item)),
                        label: '删除搜索记录 $item',
                        icon: CupertinoIcons.xmark,
                        size: 44,
                        iconSize: 12,
                        onTap: () => onDelete({item}),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
