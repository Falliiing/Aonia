import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_account.dart';
import 'feature_layout.dart';
import 'glass_popover.dart';
import 'social_widgets.dart';
import 'social_emoji.dart';
import 'search_control.dart';
import 'record_widgets.dart' show SectionTitle;

Future<bool> composeSocial(
  BuildContext context,
  StudioController studio,
  Rect anchor, {
  SocialPost? post,
  SocialComment? parent,
}) async {
  return await glassPopover<bool>(
        context,
        anchor,
        width: 390,
        title: post == null
            ? '发布笔记'
            : parent == null
            ? '回复动态'
            : '回复 ${parent.author?.name ?? '用户'}',
        builder: (_) => _Composer(studio: studio, post: post, parent: parent),
      ) ??
      false;
}

class _Composer extends StatefulWidget {
  const _Composer({required this.studio, this.post, this.parent});
  final StudioController studio;
  final SocialPost? post;
  final SocialComment? parent;
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final draft = TextEditingController(), verification = TextEditingController();
  bool busy = false, verify = false;
  String? error;
  StudioTrack? song;
  bool get hasContent =>
      draft.text.trim().isNotEmpty || (widget.post == null && song != null);

  Future<void> pickSong() async {
    FocusScope.of(context).unfocus();
    final picked = await Navigator.push<StudioTrack>(
      context,
      quiet(context)
          ? PageRouteBuilder<StudioTrack>(
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
              pageBuilder: (_, animation, secondary) =>
                  _NoteSongPicker(studio: widget.studio),
            )
          : CupertinoPageRoute<StudioTrack>(
              builder: (_) => _NoteSongPicker(studio: widget.studio),
            ),
    );
    if (mounted && picked != null) setState(() => song = picked);
  }

  @override
  void dispose() {
    draft.dispose();
    verification.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = draft.text.trim();
    if (busy || !hasContent) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final studio = widget.studio;
      if (await studio.viewer == null) {
        if (!mounted) return;
        await Navigator.push(
          context,
          featureRoute(
            context,
            QrAccountPage(
              call: studio.backend.runFeature,
              onAccountChanged: studio.refreshAccount,
            ),
          ),
        );
        if (!mounted || await studio.viewer == null) return;
      }
      if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
      final token = verification.text.trim();
      verification.clear();
      final api = SocialApi(
        (endpoint, parameters) => studio.backend.runFeature(
          endpoint,
          parameters,
          verification: token.isEmpty ? null : token,
        ),
      );
      if (widget.post case final post?) {
        await api.writeEventReply(post, text, parent: widget.parent?.id);
      } else {
        await api.publishNote(text, song: song);
      }
      if (mounted && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context, true);
      }
    } catch (failure) {
      if (mounted) {
        setState(() {
          error = socialError(failure);
          verify = verify || error!.contains('验证');
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (widget.parent case final parent?)
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 9),
          child: Text(
            displayEmoji(parent.content),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: type(13, color: palette(context).muted),
          ),
        ),
      GlassInput(
        key: const ValueKey('social-draft'),
        controller: draft,
        placeholder: widget.post == null ? '记下这一刻' : '写下你的回复',
        minLines: 2,
        maxLines: 5,
        readOnly: busy,
        decoration: fieldDecoration(context),
        onChanged: (_) => setState(() {}),
      ),
      reveal(
        context,
        error == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    error!,
                    style: type(13, color: palette(context).error),
                  ),
                ),
              ),
      ),
      reveal(
        context,
        !verify
            ? null
            : GlassInput(
                key: const ValueKey('social-verification'),
                controller: verification,
                placeholder: '网易云官方验证凭证',
                decoration: fieldDecoration(context),
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enabled: !busy,
                onChanged: (_) => setState(() {}),
              ),
      ),
      const SizedBox(height: 9),
      reveal(
        context,
        song == null
            ? null
            : Row(
                key: ValueKey(song!.id),
                children: [
                  SocialImage(song!.art, size: 36, person: false, radius: 9),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${song!.title} · ${song!.credit}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type(14),
                    ),
                  ),
                  RoundTool(
                    key: const ValueKey('note-remove-song'),
                    label: '移除歌曲',
                    icon: CupertinoIcons.xmark,
                    size: 34,
                    onTap: busy ? null : () => setState(() => song = null),
                  ),
                ],
              ),
      ),
      Row(
        children: [
          EmojiButton(
            draft: draft,
            enabled: !busy,
            changed: () => setState(() {}),
          ),
          if (widget.post == null)
            RoundTool(
              key: const ValueKey('note-pick-song'),
              label: song == null ? '附上歌曲' : '更换歌曲',
              icon: CupertinoIcons.music_note_2,
              size: 38,
              onTap: busy ? null : pickSong,
            ),
          const Spacer(),
          ActionPill(
            widget.post == null ? '发布' : '发送',
            key: const ValueKey('social-send'),
            icon: CupertinoIcons.paperplane,
            primary: true,
            onTap:
                busy ||
                    !hasContent ||
                    verify && verification.text.trim().isEmpty
                ? null
                : send,
          ),
        ],
      ),
    ],
  );
}

class _NoteSongPicker extends StatefulWidget {
  const _NoteSongPicker({required this.studio});
  final StudioController studio;
  @override
  State<_NoteSongPicker> createState() => _NoteSongPickerState();
}

class _NoteSongPickerState extends State<_NoteSongPicker> {
  Future<List<StudioTrack>>? results;
  String lastTerm = '';
  void search(String term) {
    if (term.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      lastTerm = term.trim();
      results = widget.studio.backend.searchCloud(lastTerm);
    });
  }

  Widget choice(StudioTrack track) => StudioRow(
    key: ValueKey('attach-${track.id}'),
    title: track.title,
    detail: track.credit,
    leading: SocialImage(track.art, size: 44, person: false, radius: 12),
    onTap: () => Navigator.pop(context, track),
  );
  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: '选择歌曲',
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Column(
        children: [
          SearchControl(
            id: 'note-song-search',
            hint: '搜索歌曲',
            onSubmitted: search,
            onChanged: (_) => setState(() => results = null),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: FutureBuilder<List<StudioTrack>>(
              future: results,
              builder: (context, state) {
                if (results == null) {
                  return ListView(
                    children: [
                      if (widget.studio.current case final current?) ...[
                        const SectionTitle('当前播放'),
                        choice(current),
                      ],
                    ],
                  );
                }
                if (state.connectionState != ConnectionState.done) {
                  return const Center(child: GlassActivity());
                }
                if (state.hasError) {
                  return SocialNotice(
                    '歌曲搜索失败',
                    onAction: () => search(lastTerm),
                  );
                }
                final tracks = state.data ?? [];
                if (tracks.isEmpty) return const SocialNotice('没有找到歌曲');
                return ListView.builder(
                  itemCount: tracks.length,
                  itemBuilder: (_, index) => choice(tracks[index]),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}
