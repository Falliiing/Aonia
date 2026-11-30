import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import 'design.dart';
import 'search_control.dart';
import 'cover_shelf.dart';
import 'feature_account.dart';
import 'feature_layout.dart';
import 'listening_archive.dart';
import 'profile_card.dart';
import 'playlist_page.dart';
import 'social_messages.dart';
import 'social_post.dart';
import 'social_compose.dart';
import 'social_widgets.dart';
import 'playlist_tools.dart';
import 'glass_popover.dart';

export 'playlist_page.dart' show SocialPlaylistPage;

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.studio,
    this.peer,
    this.embedded = false,
    this.showHeading = true,
  });
  final StudioController studio;
  final SocialUser? peer;
  final bool embedded;
  final bool showHeading;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  late Future<SocialUser?> future = _load();
  int revision = 0, section = 0, noteRevision = 0;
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
        onAccountChanged: widget.studio.refreshAccount,
      ),
    );
    if (mounted) reload();
  }

  Widget messagePeer() => ActionPill(
    '发私信',
    primary: true,
    key: const ValueKey('message-user'),
    onTap: () => openSocial(
      context,
      ConversationPage(studio: widget.studio, peer: widget.peer!),
    ),
    icon: CupertinoIcons.text_bubble,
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
                if (widget.showHeading)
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
                        if (widget.peer != null) messagePeer(),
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
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ModeSelector(
                      const ['歌单', '笔记'],
                      section,
                      (value) => setState(() => section = value),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.peer == null && user != null && section == 0)
                          Builder(
                            builder: (button) => RoundTool(
                              label: '管理自建歌单',
                              icon: CupertinoIcons.checkmark_alt_circle,
                              onTap: () => managePlaylists(
                                context,
                                widget.studio,
                                anchorRect(button),
                              ),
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
                        if (widget.peer == null && user != null && section == 1)
                          Builder(
                            builder: (button) => RoundTool(
                              key: const ValueKey('compose-note'),
                              label: '发布笔记',
                              icon: CupertinoIcons.square_pencil,
                              onTap: () async {
                                if (await composeSocial(
                                      context,
                                      widget.studio,
                                      anchorRect(button),
                                    ) &&
                                    mounted) {
                                  setState(() => noteRevision++);
                                }
                              },
                            ),
                          ),
                      ],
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
            builder: (context, libraryRevision, _) => _ProfilePlaylists(
              key: ValueKey('lists-${user.id}-$revision-$libraryRevision'),
              bottom: bottom,
              read: () => api.allPlaylists(user.id),
              row: (item) => CoverLink(
                key: ValueKey('profile-list-${item.id}'),
                cover: SocialImage(item.cover, person: false),
                title: item.name,
                layout: (art) => StudioRow(
                  leading: art,
                  title: item.name,
                  detail: '${item.count} 首',
                ),
                onOpen: () => openSocial(
                  context,
                  SocialPlaylistPage(studio: widget.studio, playlist: item),
                ),
              ),
            ),
          )
        else
          SocialFeed<SocialPost>(
            sliver: true,
            key: ValueKey('notes-${user.id}-$revision-$noteRevision'),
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

class _ProfilePlaylists extends StatefulWidget {
  const _ProfilePlaylists({
    super.key,
    required this.read,
    required this.row,
    required this.bottom,
  });
  final Future<List<SocialPlaylist>> Function() read;
  final Widget Function(SocialPlaylist) row;
  final double bottom;
  @override
  State<_ProfilePlaylists> createState() => _ProfilePlaylistsState();
}

class _ProfilePlaylistsState extends State<_ProfilePlaylists> {
  late Future<List<SocialPlaylist>> data = widget.read();
  String query = '';
  PlaylistOrder order = PlaylistOrder.original;
  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      pageInset(MediaQuery.sizeOf(context).width),
      10,
      pageInset(MediaQuery.sizeOf(context).width),
      widget.bottom,
    ),
    sliver: FutureBuilder<List<SocialPlaylist>>(
      future: data,
      builder: (context, result) {
        if (result.hasError) {
          return SliverToBoxAdapter(
            child: SocialNotice(
              socialError(result.error),
              onAction: () => setState(() => data = widget.read()),
            ),
          );
        }
        final source = result.data;
        if (source == null || source.isEmpty) {
          return SliverToBoxAdapter(
            child: source == null
                ? const Center(child: GlassActivity())
                : const SocialNotice('暂无公开歌单'),
          );
        }
        final visible = order.apply(source, query);
        return SliverMainAxisGroup(
          slivers: [
            SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: SearchControl(
                      id: 'profile-playlist-search',
                      hint: '搜索歌单',
                      onChanged: (text) => setState(() => query = text),
                    ),
                  ),
                  Builder(
                    builder: (button) => RoundTool(
                      key: const ValueKey('profile-playlist-sort'),
                      label: '排序：${order.label}',
                      icon: CupertinoIcons.sort_down,
                      onTap: () async {
                        final choice = await glassPopover<PlaylistOrder>(
                          context,
                          anchorRect(button),
                          title: '歌单排序',
                          builder: (context) => Column(
                            children: [
                              for (final value in PlaylistOrder.values)
                                MenuLine(
                                  value.label,
                                  CupertinoIcons.sort_down,
                                  () => Navigator.pop(context, value),
                                  selected: order == value,
                                ),
                            ],
                          ),
                        );
                        if (choice != null && mounted) {
                          setState(() => order = choice);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (visible.isEmpty)
              const SliverToBoxAdapter(child: SocialNotice('没有匹配的歌单'))
            else
              SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (context, index) => widget.row(visible[index]),
              ),
          ],
        );
      },
    ),
  );
}

class FindPeoplePage extends StatefulWidget {
  const FindPeoplePage({super.key, required this.studio, this.openSignal = 0});
  final StudioController studio;
  final int openSignal;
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
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
        child: SearchControl(
          id: 'people-input',
          hint: '昵称或用户 ID',
          openSignal: widget.openSignal,
          controller: input,
          onChanged: (text) {
            if (text.isEmpty && query.isNotEmpty) setState(() => query = '');
          },
          onSubmitted: (_) => submit(),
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
  );
}
