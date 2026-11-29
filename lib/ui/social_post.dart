import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import 'design.dart';
import 'social_widgets.dart';

String socialDate(int timestamp) {
  if (timestamp <= 0 || timestamp > 8640000000000000) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
  return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
}

class PostRow extends StatelessWidget {
  const PostRow(this.post, {super.key, this.onAuthor});
  final SocialPost post;
  final VoidCallback? onAuthor;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final avatar = SocialImage(post.author.avatar, size: 42);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: colors.line.withValues(alpha: .48)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  onAuthor == null
                      ? avatar
                      : SpringTap(
                          key: ValueKey('post-author-${post.id}'),
                          label: '查看${post.author.name}的主页',
                          onTap: onAuthor,
                          child: avatar,
                        ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      post.author.name,
                      style: type(15, weight: FontWeight.w700),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    socialDate(post.time),
                    style: mono(12, color: colors.muted),
                  ),
                ],
              ),
              if (post.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(post.text, style: type(16, height: 1.45)),
                ),
              if (post.shared.isNotEmpty || post.repost.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.fill.withValues(alpha: .64),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(11),
                      child: Text(
                        [
                          post.shared,
                          post.repost,
                        ].where((part) => part.isNotEmpty).join('\n'),
                        style: type(14, color: colors.muted),
                      ),
                    ),
                  ),
                ),
              if (post.pictures.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final columns = post.pictures.length == 1
                          ? 1
                          : post.pictures.length == 2
                          ? 2
                          : 3;
                      final width =
                          ((bounds.maxWidth - (columns - 1) * 5) / columns)
                              .clamp(1.0, columns == 1 ? 360.0 : 180.0);
                      return Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: [
                          for (final (index, image) in post.pictures.indexed)
                            SpringTap(
                              label: '查看第 ${index + 1} 张图片',
                              hint: false,
                              radius: 16,
                              onTap: () =>
                                  openSocial(context, _PhotoPage(image)),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: SizedBox(
                                  width: width,
                                  height: columns == 1 ? width * .64 : width,
                                  child: _Photo(image, fit: BoxFit.cover),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.url, {this.fit = BoxFit.contain});
  final String url;
  final BoxFit fit;
  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: palette(context).fill,
      child: Center(
        child: Icon(CupertinoIcons.photo, color: palette(context).muted),
      ),
    );
    return Image.network(
      url,
      fit: fit,
      cacheWidth: fit == BoxFit.cover ? 640 : null,
      errorBuilder: (_, error, stack) => fallback,
      frameBuilder: (context, child, frame, sync) =>
          artworkFrame(context, child, frame, sync, fallback),
    );
  }
}

class _PhotoPage extends StatelessWidget {
  const _PhotoPage(this.url);
  final String url;
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff101013),
    child: SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              child: SizedBox.expand(child: _Photo(url)),
            ),
          ),
          Positioned(
            top: 12,
            right: 14,
            child: RoundTool(
              label: '关闭图片',
              icon: CupertinoIcons.xmark,
              color: white,
              fill: const Color(0x66505056),
              onTap: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ),
  );
}
