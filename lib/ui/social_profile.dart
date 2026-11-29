import 'package:material_ui/material_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_account.dart';
import 'feature_layout.dart';
import 'frosted.dart';
import 'record_widgets.dart';
import 'social_messages.dart';
import 'social_widgets.dart';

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
  int revision = 0;
  Future<SocialUser?> _load() async {
    final target = widget.peer ?? await api.me();
    return target == null ? null : await api.profile(target.id);
  }

  void reload() {
    setState(() {
      future = _load();
      revision++;
    });
  }

  Future<void> login() async {
    await openSocial(
      context,
      QrAccountPage(call: widget.studio.backend.runFeature),
    );
    if (mounted) reload();
  }

  Widget tools(SocialUser? user) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      if (widget.peer == null) ...[
        OutlinedButton.icon(
          key: const ValueKey('find-friends'),
          onPressed: () =>
              openSocial(context, FindPeoplePage(studio: widget.studio)),
          icon: const Icon(Icons.person_search_outlined),
          label: const Text('找人'),
        ),
        if (user != null)
          OutlinedButton.icon(
            key: const ValueKey('open-inbox'),
            onPressed: () => openSocial(
              context,
              InboxPage(studio: widget.studio, viewer: user),
            ),
            icon: const Icon(Icons.mail_outline_rounded),
            label: const Text('私信'),
          ),
      ] else
        FilledButton.icon(
          key: const ValueKey('message-user'),
          onPressed: () => openSocial(
            context,
            ConversationPage(studio: widget.studio, peer: widget.peer!),
          ),
          icon: const Icon(Icons.chat_bubble_outline_rounded),
          label: const Text('发私信'),
        ),
    ],
  );
  Widget header(SocialUser user) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xffd0dfd6), Color(0xffe5ecd9)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              if (user.cover != null)
                Positioned.fill(
                  child: Image.network(
                    user.cover!,
                    fit: BoxFit.cover,
                    cacheWidth: 920,
                    errorBuilder: (_, error, stack) => const SizedBox.shrink(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 64),
                child: FrostedSurface(
                  radius: BorderRadius.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        SocialImage(user.avatar, size: 56),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: type(22, weight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${user.follows} 关注   ${user.followers} 粉丝',
                                style: type(13, color: muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (user.signature.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 12, 3, 0),
          child: Text(
            user.signature,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: type(14, color: muted),
          ),
        ),
      const SizedBox(height: 12),
      tools(user),
      const SizedBox(height: 20),
      Text('歌单', style: type(20, weight: FontWeight.w700)),
      const SizedBox(height: 5),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final content = FutureBuilder<SocialUser?>(
      future: future,
      builder: (context, result) {
        if (result.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (result.hasError) {
          return Center(
            child: SocialNotice(socialError(result.error), onAction: reload),
          );
        }
        final user = result.data;
        if (user == null) {
          return Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SocialNotice(
                    '登录网易云',
                    label: '扫码登录',
                    icon: Icons.account_circle_outlined,
                    onAction: login,
                  ),
                  tools(null),
                ],
              ),
            ),
          );
        }
        return SocialFeed<SocialPlaylist>(
          key: ValueKey('profile-${user.id}-$revision'),
          bottom: widget.embedded ? 185 : 28,
          header: header(user),
          load: (offset, _) => api.playlists(user.id, offset),
          identity: (item) => item.id,
          empty: '暂无公开歌单',
          row: (item, items) => ListTile(
            key: ValueKey('profile-list-${item.id}'),
            contentPadding: EdgeInsets.zero,
            leading: SocialImage(item.cover, person: false),
            title: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text('${item.count} 首'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => openSocial(
              context,
              SocialPlaylistPage(studio: widget.studio, playlist: item),
            ),
          ),
        );
      },
    );
    return widget.embedded
        ? content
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
          child: TextField(
            key: const ValueKey('people-input'),
            controller: input,
            onSubmitted: (_) => submit(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: '昵称或用户 ID',
              prefixIcon: const Icon(Icons.person_search_outlined),
              suffixIcon: IconButton(
                tooltip: '搜索用户',
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: submit,
              ),
              filled: true,
              fillColor: const Color(0xffeaf0e8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(19),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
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
                  row: (user, items) => ListTile(
                    key: ValueKey('person-${user.id}'),
                    contentPadding: EdgeInsets.zero,
                    leading: SocialImage(user.avatar),
                    title: Text(user.name),
                    subtitle: user.signature.isEmpty
                        ? null
                        : Text(
                            user.signature,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => openSocial(
                      context,
                      ProfilePage(studio: widget.studio, peer: user),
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
  });
  final StudioController studio;
  final SocialPlaylist playlist;
  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: playlist.name,
    child: SocialFeed<StudioTrack>(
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
  );
}
