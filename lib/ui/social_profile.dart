import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'appearance_page.dart';
import 'feature_account.dart';
import 'feature_layout.dart';
import 'listening_archive.dart';
import 'profile_card.dart';
import 'record_widgets.dart';
import 'social_messages.dart';
import 'social_post.dart';
import 'social_widgets.dart';
import 'playlist_tools.dart';
import 'glass_popover.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.studio,
    this.peer,
    this.embedded = false,
  });
  final StudioController studio;
  final SocialUser? peer;
  final bool embedded;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  late Future<SocialUser?> future = _load();
  int revision = 0, section = 0;
  Future<Membership?>? membership;
  Future<String?>? pendant, total, background;
  Future<T?> optional<T>(Future<T?> request) async {
    try {
      return await request;
    } catch (_) {
      return null;
    }
  }

  Future<SocialUser?> _load() async {
    final generation = revision;
    final target = widget.peer ?? await api.me();
    if (target == null || !mounted || generation != revision) return null;
    final account = await api.profile(target.id);
    if (mounted && generation == revision) {
      membership = optional(api.membership(account.id));
      final details = optional(api.decoration(account.id));
      pendant = details.then((value) => value?.pendant);
      background = details.then(
        (value) => value?.background ?? account.cover ?? target.cover,
      );
      total = widget.peer == null ? api.listeningTotal() : null;
      total?.ignore();
    }
    return account;
  }

  void reload() {
    setState(() {
      revision++;
      total = null;
      background = null;
      membership = null;
      pendant = null;
      future = _load();
    });
  }

  Future<void> login({bool signedIn = false}) async {
    await openSocial(
      context,
      QrAccountPage(
        signedIn: signedIn,
        call: widget.studio.backend.runFeature,
        onAccountChanged: widget.studio.refreshLibrary,
      ),
    );
    if (mounted) reload();
  }

  Widget tools(SocialUser? user) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      if (widget.peer == null) ...[
        if (user != null)
          RoundTool(
            label: '账号管理',
            icon: CupertinoIcons.person_crop_circle,
            onTap: () => login(signedIn: true),
          ),
        RoundTool(
          key: const ValueKey('profile-settings'),
          label: '外观设置',
          icon: CupertinoIcons.settings,
          onTap: () => openSocial(context, const AppearancePage()),
        ),
        ActionPill(
          '找人',
          key: const ValueKey('find-friends'),
          onTap: () =>
              openSocial(context, FindPeoplePage(studio: widget.studio)),
          icon: CupertinoIcons.person_2,
        ),
        if (user != null)
          ActionPill(
            '私信',
            key: const ValueKey('open-inbox'),
            onTap: () => openSocial(
              context,
              InboxPage(studio: widget.studio, viewer: user),
            ),
            icon: CupertinoIcons.envelope,
          ),
      ] else
        ActionPill(
          '发私信',
          primary: true,
          key: const ValueKey('message-user'),
          onTap: () => openSocial(
            context,
            ConversationPage(studio: widget.studio, peer: widget.peer!),
          ),
          icon: CupertinoIcons.text_bubble,
        ),
    ],
  );
  Widget profileBody(SocialUser? user) {
    final side = pageInset(MediaQuery.sizeOf(context).width);
    final bottom = widget.embedded
        ? dockClearance(widget.studio.current != null)
        : 28.0;
    return CustomScrollView(
      key: ValueKey('profile-${user?.id ?? 'guest'}'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        GlassRefresh(
          onRefresh: () async {
            reload();
            await future;
          },
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 10, side, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 4,
                    children: [
                      Text(
                        widget.peer == null ? '我的主页' : '音乐主页',
                        style: type(30, weight: FontWeight.w700),
                      ),
                      tools(user),
                    ],
                  ),
                ),
                ProfileCard(
                  user: user,
                  background: background,
                  onConnections: user == null
                      ? null
                      : (followers) => openSocial(
                          context,
                          FeatureFrame(
                            name: followers ? '粉丝' : '关注',
                            child: SocialFeed<SocialUser>(
                              load: (offset, _) => api.connections(
                                user.id,
                                offset,
                                followers: followers,
                              ),
                              identity: (person) => person.id,
                              empty: followers ? '暂无可见粉丝' : '暂无可见关注',
                              row: (person, _) => StudioRow(
                                title: person.name,
                                detail: person.signature,
                                leading: SocialImage(person.avatar),
                                onTap: () => openSocial(
                                  context,
                                  ProfilePage(
                                    studio: widget.studio,
                                    peer: person,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                  membership: membership,
                  total: total,
                  pendant: pendant,
                  onLogin: user == null ? login : null,
                  onArchive: widget.peer != null
                      ? null
                      : user == null
                      ? login
                      : () => openSocial(
                          context,
                          ListeningArchive(studio: widget.studio),
                        ),
                ),
                const SizedBox(height: 19),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ModeSelector(
                        const ['歌单', '笔记'],
                        section,
                        (value) => setState(() => section = value),
                      ),
                    ),
                    if (widget.peer == null && user != null && section == 0)
                      Builder(
                        builder: (button) => RoundTool(
                          label: '新建歌单',
                          icon: CupertinoIcons.folder_badge_plus,
                          onTap: () => createPlaylist(
                            context,
                            widget.studio,
                            anchorRect(button),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (user == null)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 8, side, bottom),
            sliver: SliverToBoxAdapter(
              child: softSwap(
                context,
                child: SocialNotice(
                  section == 0 ? '登录后查看歌单' : '登录后查看自己发布的笔记',
                  key: ValueKey(section),
                  icon: section == 0
                      ? CupertinoIcons.music_albums
                      : CupertinoIcons.doc_text,
                ),
              ),
            ),
          )
        else if (section == 0)
          ValueListenableBuilder(
            valueListenable: widget.studio.libraryRevision,
            builder: (context, libraryRevision, _) =>
                SocialFeed<SocialPlaylist>(
                  sliver: true,
                  key: ValueKey('lists-${user.id}-$revision-$libraryRevision'),
                  bottom: bottom,
                  load: (offset, _) => api.playlists(user.id, offset),
                  identity: (item) => item.id,
                  empty: '暂无公开歌单',
                  row: (item, items) => StudioRow(
                    key: ValueKey('profile-list-${item.id}'),
                    leading: SocialImage(item.cover, person: false),
                    title: item.name,
                    detail: '${item.count} 首',
                    onTap: () => openSocial(
                      context,
                      SocialPlaylistPage(studio: widget.studio, playlist: item),
                    ),
                  ),
                ),
          )
        else
          SocialFeed<SocialPost>(
            sliver: true,
            key: ValueKey('notes-${user.id}-$revision'),
            start: -1,
            bottom: bottom,
            load: (before, _) => api.posts(before, author: user.id),
            identity: (item) => item.id,
            empty: '还没有发布笔记',
            row: (item, items) => PostRow(
              item,
              studio: widget.studio,
              key: ValueKey('note-${item.id}'),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<SocialUser?>(
      future: future,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return softSwap(
            context,
            expand: true,
            child: const Center(
              key: ValueKey('loading'),
              child: GlassActivity(),
            ),
          );
        }
        if (result.hasError) {
          return softSwap(
            context,
            expand: true,
            child: Center(
              key: const ValueKey('error'),
              child: SocialNotice(socialError(result.error), onAction: reload),
            ),
          );
        }
        return softSwap(context, expand: true, child: profileBody(result.data));
      },
    );
    return widget.embedded
        ? Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: content,
            ),
          )
        : FeatureFrame(name: widget.peer?.name ?? '我的主页', child: content);
  }
}

class FindPeoplePage extends StatefulWidget {
  const FindPeoplePage({super.key, required this.studio});
  final StudioController studio;
  @override
  State<FindPeoplePage> createState() => _FindPeoplePageState();
}

class _FindPeoplePageState extends State<FindPeoplePage> {
  final input = TextEditingController();
  String query = '';
  int revision = 0;
  late final api = SocialApi(widget.studio.backend.runFeature);
  void submit() {
    FocusScope.of(context).unfocus();
    setState(() {
      query = input.text.trim();
      revision++;
    });
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: '找人',
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
          child: GlassInput(
            key: const ValueKey('people-input'),
            controller: input,
            onSubmitted: (_) => submit(),
            textInputAction: TextInputAction.search,
            placeholder: '昵称或用户 ID',
            decoration: fieldDecoration(context),
            padding: const EdgeInsets.all(12),
            prefix: const Padding(
              padding: EdgeInsets.only(left: 14),
              child: Icon(CupertinoIcons.person_2, size: 18),
            ),
            suffix: RoundTool(
              label: '搜索用户',
              icon: CupertinoIcons.arrow_right,
              onTap: submit,
            ),
          ),
        ),
        Expanded(
          child: softSwap(
            context,
            expand: true,
            child: query.isEmpty
                ? const SizedBox.shrink()
                : SocialFeed<SocialUser>(
                    key: ValueKey(revision),
                    load: (offset, _) async {
                      final id = socialId(query);
                      if (id != null && offset == 0) {
                        return SocialPage([await api.profile(id)]);
                      }
                      return api.findUsers(query, offset);
                    },
                    identity: (user) => user.id,
                    empty: '没有找到用户',
                    row: (user, items) => StudioRow(
                      key: ValueKey('person-${user.id}'),
                      leading: SocialImage(user.avatar),
                      title: user.name,
                      detail: user.signature,
                      onTap: () => openSocial(
                        context,
                        ProfilePage(studio: widget.studio, peer: user),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    ),
  );
}

class SocialPlaylistPage extends StatelessWidget {
  const SocialPlaylistPage({
    super.key,
    required this.studio,
    required this.playlist,
    this.onBack,
  });
  final StudioController studio;
  final SocialPlaylist playlist;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: playlist.name,
    onBack: onBack,
    trailing: FutureBuilder(
      future: studio.library,
      builder: (context, snapshot) {
        final uid = snapshot.data?.viewer?.id;
        return reveal(
          context,
          uid != null && playlist.deletableBy(uid)
              ? RoundTool(
                  label: '删除歌单',
                  icon: CupertinoIcons.trash,
                  onTap: () async {
                    if (await deletePlaylist(context, studio, playlist, uid) &&
                        context.mounted) {
                      if (onBack != null) {
                        onBack!();
                      } else {
                        Navigator.maybePop(context);
                      }
                    }
                  },
                )
              : null,
          axis: Axis.horizontal,
        );
      },
    ),
    child: ValueListenableBuilder(
      valueListenable: studio.libraryRevision,
      builder: (context, revision, _) => SocialFeed<StudioTrack>(
        bottom: onBack == null ? 28 : dockClearance(studio.current != null),
        key: ValueKey(revision),
        load: (offset, _) =>
            SocialApi(studio.backend.runFeature).songs(playlist.id, offset),
        identity: (song) => song.id,
        empty: '歌单里还没有歌曲',
        row: (song, items) => ListenableBuilder(
          listenable: studio,
          builder: (context, child) => TrackRow(
            track: song,
            onlineArt: true,
            order: items.indexOf(song),
            studio: studio,
            playlist: items,
          ),
        ),
      ),
    ),
  );
}
