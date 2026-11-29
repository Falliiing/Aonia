import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';

class SongCommentsPage extends StatefulWidget {
  const SongCommentsPage({super.key, required this.studio, required this.song});
  final StudioController studio;
  final StudioTrack song;
  @override
  State<SongCommentsPage> createState() => _SongCommentsPageState();
}

class _SongCommentsPageState extends State<SongCommentsPage> {
  bool newest = false;
  late final api = SocialApi(widget.studio.backend.runFeature);
  @override
  Widget build(BuildContext context) {
    final song = widget.song, sort = newest;
    return FeatureFrame(
      name: '歌曲评论',
      child: softSwap(
        context,
        expand: true,
        child: SocialFeed<SocialComment>(
          key: ValueKey(sort),
          start: 1,
          load: (page, cursor) => api.comments(
            song.remoteId,
            newest: sort,
            page: page,
            cursor: cursor,
          ),
          identity: (item) => item.id,
          empty: '暂无评论',
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  RecordArt(
                    song,
                    backend: widget.studio.backend,
                    online: true,
                    size: 68,
                    radius: 18,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          style: type(21, weight: FontWeight.w700),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          song.credit,
                          style: type(14, color: palette(context).muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final value in [false, true])
                    ActionPill(
                      value ? '最新' : '热门',
                      key: ValueKey('comment-sort-$value'),
                      selected: sort == value,
                      onTap: () => setState(() => newest = value),
                    ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
          row: (item, items) {
            final author = item.author;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    button: author != null,
                    label: author == null ? '已注销用户' : '查看${author.name}的主页',
                    child: SpringTap(
                      label: author == null ? '已注销用户' : '查看${author.name}的主页',
                      radius: 30,
                      key: ValueKey('comment-user-${item.id}'),
                      onTap: author == null
                          ? null
                          : () => openSocial(
                              context,
                              ProfilePage(studio: widget.studio, peer: author),
                            ),
                      child: SocialImage(author?.avatar, size: 44),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          author?.name ?? '已注销用户',
                          style: type(14, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        CopyText(item.content, style: type(15)),
                        if (item.count > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('${item.count} 赞', style: mono(11)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
