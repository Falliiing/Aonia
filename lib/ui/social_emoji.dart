import 'package:cupertino_ui/cupertino_ui.dart';

import 'design.dart';
import 'glass_popover.dart';

const cloudEmoji = {
  '大笑': '😄',
  '可爱': '😊',
  '憨笑': '😁',
  '色': '😍',
  '亲亲': '😘',
  '爱心': '❤️',
  '心碎': '💔',
  '晕': '😵',
  '流泪': '😢',
  '多多大哭': '😭',
  '流感': '😷',
  '生病': '🤒',
  '吐舌': '😛',
  '呲牙': '😬',
  '惊恐': '😱',
  '大哭': '😭',
  '哀伤': '😞',
  '皱眉': '😟',
  '心动': '💓',
  '星星': '🌟',
  '强': '👍',
  '弱': '👎',
  '拜': '🙏',
  '握手': '🤝',
  '鼓掌': '👏',
  '幽灵': '👻',
  '汗': '😓',
  '流汗': '😓',
  '发怒': '😠',
  '怒': '😡',
  '惶恐': '😨',
  '撇嘴': '😒',
  '奸笑': '😏',
  '鬼脸': '😜',
  '吐': '🤮',
  '困': '😴',
  '钟情': '🥰',
  '小鸡': '🐤',
  '猪': '🐷',
  '狗': '🐶',
  '西西机智': '😎',
  '狗头': '🐶',
  '捂脸': '🤦',
  '笑哭': '😂',
  '蛋糕': '🎂',
  '礼物': '🎁',
  '鲜花': '💐',
  '玫瑰': '🌹',
  '音乐': '🎵',
  '耳机': '🎧',
  '外星': '👽',
  '圣诞': '🎄',
  '钻石': '💎',
  '发': '🧧',
  '便便': '💩',
};

final _tag = RegExp(r'\[([^\[\]\r\n]{1,16})\]');
String displayEmoji(String text) => text.contains('[')
    ? text.replaceAllMapped(_tag, (match) => cloudEmoji[match[1]] ?? match[0]!)
    : text;

void insertEmoji(TextEditingController draft, String glyph) {
  final value = draft.value;
  final range =
      value.selection.isValid && value.selection.end <= value.text.length
      ? value.selection
      : TextSelection.collapsed(offset: value.text.length);
  draft.value = value
      .replaced(range, glyph)
      .copyWith(
        selection: TextSelection.collapsed(offset: range.start + glyph.length),
        composing: TextRange.empty,
      );
}

class EmojiButton extends StatelessWidget {
  const EmojiButton({
    super.key,
    required this.draft,
    required this.changed,
    this.enabled = true,
  });
  final TextEditingController draft;
  final VoidCallback changed;
  final bool enabled;
  @override
  Widget build(BuildContext context) => RoundTool(
    label: '插入表情',
    icon: CupertinoIcons.smiley,
    size: 38,
    onTap: !enabled
        ? null
        : () async {
            final glyph = await glassPopover<String>(
              context,
              anchorRect(context),
              title: '表情',
              width: 310,
              builder: (panel) => Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (final entry in cloudEmoji.entries)
                    SpringTap(
                      label: entry.key,
                      radius: 14,
                      onTap: () => Navigator.pop(panel, entry.value),
                      child: SizedBox.square(
                        dimension: 40,
                        child: Center(
                          child: Text(entry.value, style: type(22)),
                        ),
                      ),
                    ),
                ],
              ),
            );
            if (context.mounted && glyph != null) {
              insertEmoji(draft, glyph);
              changed();
            }
          },
  );
}
