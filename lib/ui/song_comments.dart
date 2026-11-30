import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'frosted.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';
import 'social_emoji.dart';

class SongCommentsPage extends StatefulWidget {
  const SongCommentsPage({super.key, required this.studio, required this.song});
  final StudioController studio;
  final StudioTrack song;
  @override
  State<SongCommentsPage> createState() => _SongCommentsPageState();
}

class _SongCommentsPageState extends State<SongCommentsPage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  final draft = TextEditingController();
  bool newest = false, sending = false;
  int revision = 0;
  SocialComment? reply;
  String? feedback;
  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (sending || draft.text.trim().isEmpty) return;
    setState(() {
      sending = true;
      feedback = null;
    });
    try {
      await api.writeComment(
        widget.song.remoteId,
        draft.text,
        parent: reply?.id,
      );
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      setState(() {
        draft.clear();
        reply = null;
        newest = true;
        revision++;
        feedback = '已发送';
      });
    } catch (error) {
      if (mounted) setState(() => feedback = socialError(error));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song, sort = newest, colors = palette(context);
    return FeatureFrame(
      name: '歌曲评论',
      child: Column(
        children: [
          Expanded(
            child: softSwap(
              context,
              expand: true,
              child: SocialFeed<SocialComment>(
                key: ValueKey((sort, revision)),
                start: 1,
                load: (page, cursor) => api.comments(
                  song.remoteId,
                  newest: sort,
                  page: page,
                  cursor: cursor,
                ),
                identity: (item) => item.id,
                empty: '还没有评论',
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StudioRow(
                      title: song.title,
                      detail: song.credit,
                      leading: RecordArt(
                        song,
                        backend: widget.studio.backend,
                        online: true,
                        size: 64,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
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
                    const SizedBox(height: 12),
                  ],
                ),
                row: (item, _) => CommentTile(
                  key: ValueKey('comment-${item.id}'),
                  item: item,
                  studio: widget.studio,
                  onLike: (like) =>
                      api.likeComment(song.remoteId, item.id, like),
                  onReply: sending
                      ? null
                      : () => setState(() {
                          reply = item;
                          feedback = null;
                        }),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
            child: FrostedSurface(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    reveal(
                      context,
                      reply == null
                          ? null
                          : Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '回复 ${reply!.author?.name ?? '用户'}',
                                    style: type(13, color: colors.accent),
                                  ),
                                ),
                                RoundTool(
                                  label: '取消回复',
                                  icon: CupertinoIcons.xmark,
                                  onTap: sending
                                      ? null
                                      : () => setState(() => reply = null),
                                ),
                              ],
                            ),
                    ),
                    reveal(
                      context,
                      feedback == null
                          ? null
                          : Semantics(
                              liveRegion: true,
                              child: Text(
                                feedback!,
                                style: type(13, color: colors.muted),
                              ),
                            ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: GlassInput(
                            key: const ValueKey('comment-draft'),
                            controller: draft,
                            readOnly: sending,
                            onChanged: (_) => setState(() {}),
                            placeholder: reply == null ? '写下你的评论' : '写下你的回复',
                            minLines: 1,
                            maxLines: 3,
                          ),
                        ),
                        EmojiButton(
                          draft: draft,
                          enabled: !sending,
                          changed: () => setState(() {}),
                        ),
                        RoundTool(
                          key: const ValueKey('comment-send'),
                          label: '发送评论',
                          icon: CupertinoIcons.arrow_up_circle_fill,
                          color: colors.accent,
                          iconSize: 29,
                          onTap: sending || draft.text.trim().isEmpty
                              ? null
                              : send,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CommentTile extends StatefulWidget {
  const CommentTile({
    super.key,
    required this.item,
    required this.studio,
    this.onLike,
    this.onReply,
  });
  final SocialComment item;
  final StudioController studio;
  final Future<void> Function(bool)? onLike;
  final VoidCallback? onReply;
  @override
  State<CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends State<CommentTile> {
  late bool liked = widget.item.liked;
  late int count = widget.item.count;
  bool busy = false;
  String? error;
  @override
  void didUpdateWidget(CommentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item != widget.item) {
      liked = widget.item.liked;
      count = widget.item.count;
    }
  }

  Future<void> like() async {
    if (busy) return;
    final next = !liked;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.onLike!(next);
      if (mounted) {
        setState(() {
          liked = next;
          count = (count + (next ? 1 : -1)).clamp(0, 1 << 52);
        });
      }
    } catch (failure) {
      if (mounted) setState(() => error = socialError(failure));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item, author = item.author, colors = palette(context);
    final date = item.time > 0 && item.time < 8640000000000000
        ? DateTime.fromMillisecondsSinceEpoch(item.time)
        : null;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SpringTap(
            key: ValueKey('comment-user-${item.id}'),
            label: author == null ? '已注销用户' : '查看${author.name}的主页',
            onTap: author == null
                ? null
                : () => openSocial(
                    context,
                    ProfilePage(studio: widget.studio, peer: author),
                  ),
            child: SocialImage(author?.avatar, size: 38),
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
                if (date != null)
                  Text(
                    '${date.year}.${date.month}.${date.day}',
                    style: mono(11, color: colors.muted),
                  ),
                const SizedBox(height: 6),
                CopyText(
                  displayEmoji(item.content),
                  style: type(16, height: 1.45),
                ),
                for (final quote in item.quotes)
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: colors.line, width: 2),
                        ),
                      ),
                      padding: const EdgeInsets.only(left: 9),
                      child: Text(
                        displayEmoji(quote),
                        style: type(14, color: colors.muted),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    if (widget.onReply != null)
                      SpringTap(
                        key: ValueKey('reply-${item.id}'),
                        label: '回复评论',
                        onTap: widget.onReply,
                        hint: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 2,
                          ),
                          child: Text(
                            '回复',
                            style: type(13, color: colors.muted),
                          ),
                        ),
                      ),
                    const Spacer(),
                    SpringTap(
                      key: ValueKey('like-${item.id}'),
                      label: '${liked ? '已赞' : '赞'}，$count',
                      selected: liked,
                      onTap: widget.onLike == null || busy ? null : like,
                      hint: false,
                      child: Padding(
                        padding: const EdgeInsets.all(9),
                        child: Row(
                          children: [
                            softSwap(
                              context,
                              child: Icon(
                                liked
                                    ? CupertinoIcons.heart_fill
                                    : CupertinoIcons.heart,
                                key: ValueKey(liked),
                                color: liked ? colors.accent : colors.muted,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$count',
                              style: mono(12, color: colors.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (error != null)
                  Text(error!, style: type(12, color: colors.error)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
