import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_account.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';

class CloudDiscoveryPage extends StatelessWidget {
  const CloudDiscoveryPage({super.key, required this.studio});
  final StudioController studio;
  @override
  Widget build(BuildContext context) =>
      _PlaylistShelf(studio: studio, charts: false);
}

class CloudChartsPage extends StatelessWidget {
  const CloudChartsPage({super.key, required this.studio});
  final StudioController studio;
  @override
  Widget build(BuildContext context) =>
      _PlaylistShelf(studio: studio, charts: true);
}

class _PlaylistShelf extends StatelessWidget {
  const _PlaylistShelf({required this.studio, required this.charts});
  final StudioController studio;
  final bool charts;
  @override
  Widget build(BuildContext context) {
    final api = SocialApi(studio.backend.runFeature), colors = palette(context);
    return SocialFeed<SocialPlaylist>(
      bottom: 24,
      load: (_, cursor) => charts ? api.charts() : api.recommendations(),
      identity: (list) => list.id,
      empty: charts ? '暂无排行榜' : '暂无推荐歌单',
      row: (list, lists) => StudioRow(
        key: ValueKey('online-playlist-${list.id}'),
        title: list.name,
        detail: '${list.count} 首',
        leading: SocialImage(list.cover, size: 56, person: false),
        trailing: charts
            ? Text(
                '${lists.indexOf(list) + 1}',
                style: mono(20, color: colors.muted),
              )
            : null,
        onTap: () => openSocial(
          context,
          SocialPlaylistPage(studio: studio, playlist: list),
        ),
      ),
    );
  }
}

class CloudLikesPage extends StatefulWidget {
  const CloudLikesPage({super.key, required this.studio});
  final StudioController studio;
  @override
  State<CloudLikesPage> createState() => _CloudLikesPageState();
}

class _CloudLikesPageState extends State<CloudLikesPage> {
  List<StudioTrack> songs = [];
  Object? error;
  bool busy = true, guest = false;
  int generation = 0;
  Future<void> load() async {
    final serial = ++generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final api = SocialApi(widget.studio.backend.runFeature),
          viewer = await api.me();
      if (!mounted || serial != generation) return;
      final incoming = viewer == null
          ? <StudioTrack>[]
          : await api.likedTracks(viewer.id);
      if (!mounted || serial != generation) return;
      guest = viewer == null;
      songs = incoming;
      widget.studio.setCloudFavorites(incoming);
    } catch (failure) {
      if (mounted && serial == generation) error = failure;
    } finally {
      if (mounted && serial == generation) setState(() => busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    final visible = songs
        .where((song) => widget.studio.liked(song, online: true))
        .toList();
    final phase = busy
        ? 'loading'
        : error != null
        ? 'error'
        : guest
        ? 'guest'
        : visible.isEmpty
        ? 'empty'
        : 'songs';
    return softSwap(
      context,
      expand: true,
      child: CustomScrollView(
        key: ValueKey(phase),
        primary: false,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          GlassRefresh(onRefresh: load),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              dockClearance(widget.studio.current != null),
            ),
            sliver: busy || guest || error != null || visible.isEmpty
                ? SliverToBoxAdapter(
                    child: busy
                        ? const Center(child: GlassActivity())
                        : error != null
                        ? SocialNotice(socialError(error), onAction: load)
                        : guest
                        ? SocialNotice(
                            '登录后查看网易云喜欢',
                            label: '扫码登录',
                            onAction: () async {
                              await openSocial(
                                context,
                                QrAccountPage(
                                  call: widget.studio.backend.runFeature,
                                ),
                              );
                              if (mounted) await load();
                            },
                          )
                        : const SocialNotice('还没有喜欢的歌曲'),
                  )
                : SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) => softSwap(
                      context,
                      child: TrackRow(
                        key: ValueKey(visible[index].id),
                        track: visible[index],
                        order: index,
                        studio: widget.studio,
                        playlist: visible,
                        onlineArt: true,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
