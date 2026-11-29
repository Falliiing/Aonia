import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_account.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';
import 'feature_layout.dart';

class RecommendationPage extends StatefulWidget {
  const RecommendationPage({super.key, required this.studio});
  final StudioController studio;
  @override
  State<RecommendationPage> createState() => _RecommendationPageState();
}

class _RecommendationPageState extends State<RecommendationPage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  late Future<bool> account;
  late Future<({List<SocialPlaylist> items, bool daily})> playlists;
  late Future<({List<StudioTrack> items, bool daily})> songs;
  @override
  void initState() {
    super.initState();
    request();
  }

  Future<({List<T> items, bool daily})> shelf<T>(
    Future<List<T>> Function(bool) read,
  ) async {
    if (await account) {
      try {
        final items = await read(true);
        if (items.isNotEmpty) return (items: items, daily: true);
      } catch (_) {}
    }
    return (items: await read(false), daily: false);
  }

  void request() {
    account = api.me().then((value) => value != null, onError: (_) => false);
    playlists = shelf(
      (daily) async => (await api.recommendations(daily: daily)).items,
    );
    songs = shelf((daily) => api.recommendedSongs(daily: daily));
  }

  Future<void> refresh() async {
    setState(request);
    await Future.wait<void>([
      playlists.then<void>((_) {}, onError: (_) {}),
      songs.then<void>((_) {}, onError: (_) {}),
    ]);
  }

  Widget pending(AsyncSnapshot<Object?> result) => result.hasError
      ? SocialNotice(socialError(result.error), onAction: refresh)
      : const Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: GlassActivity()),
        );

  @override
  Widget build(BuildContext context) {
    final side = pageInset(MediaQuery.sizeOf(context).width);
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        GlassRefresh(onRefresh: refresh),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            side,
            12,
            side,
            dockClearance(widget.studio.current != null),
          ),
          sliver: SliverList.list(
            children: [
              Text('推荐', style: type(32, weight: FontWeight.w700)),
              const SizedBox(height: 16),
              FutureBuilder(
                future: playlists,
                builder: (context, snapshot) {
                  final values = snapshot.data;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(
                        values?.daily == true ? '为你精选' : '推荐歌单',
                        trailing: RoundTool(
                          key: const ValueKey('open-discovery'),
                          label: '更多歌单',
                          icon: CupertinoIcons.chevron_forward,
                          onTap: () => openSocial(
                            context,
                            FeatureFrame(
                              name: '推荐歌单',
                              child: CloudDiscoveryPage(studio: widget.studio),
                            ),
                          ),
                        ),
                      ),
                      if (values == null)
                        pending(snapshot)
                      else if (values.items.isEmpty)
                        const SocialNotice('暂无推荐歌单')
                      else
                        LayoutBuilder(
                          builder: (context, box) {
                            final size = (box.maxWidth * .38).clamp(
                              118.0,
                              182.0,
                            );
                            return SizedBox(
                              height:
                                  size +
                                  MediaQuery.textScalerOf(context).scale(39) +
                                  14,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: values.items.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 15),
                                itemBuilder: (context, index) {
                                  final list = values.items[index];
                                  return SizedBox(
                                    width: size,
                                    child: SpringTap(
                                      label: list.name,
                                      hint: false,
                                      key: ValueKey(
                                        'recommended-list-${list.id}',
                                      ),
                                      onTap: () => openSocial(
                                        context,
                                        SocialPlaylistPage(
                                          studio: widget.studio,
                                          playlist: list,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SocialImage(
                                            list.cover,
                                            size: size,
                                            person: false,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            list.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: type(
                                              15,
                                              weight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              FutureBuilder(
                future: songs,
                builder: (context, snapshot) {
                  final values = snapshot.data;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(values?.daily == true ? '每日推荐' : '推荐新歌'),
                      const SizedBox(height: 7),
                      if (values == null)
                        pending(snapshot)
                      else if (values.items.isEmpty)
                        const SocialNotice('暂无推荐歌曲')
                      else
                        for (final (index, song) in values.items.indexed)
                          TrackRow(
                            track: song,
                            order: index,
                            studio: widget.studio,
                            playlist: values.items,
                            onlineArt: true,
                          ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CloudDiscoveryPage extends StatelessWidget {
  const CloudDiscoveryPage({super.key, required this.studio});
  final StudioController studio;
  @override
  Widget build(BuildContext context) =>
      _PlaylistShelf(studio: studio, charts: false);
}

class CloudChartsPage extends StatelessWidget {
  const CloudChartsPage({super.key, required this.studio, this.onOpen});
  final StudioController studio;
  final ValueChanged<SocialPlaylist>? onOpen;
  @override
  Widget build(BuildContext context) =>
      _PlaylistShelf(studio: studio, charts: true, onOpen: onOpen);
}

class _PlaylistShelf extends StatelessWidget {
  const _PlaylistShelf({
    required this.studio,
    required this.charts,
    this.onOpen,
  });
  final StudioController studio;
  final bool charts;
  final ValueChanged<SocialPlaylist>? onOpen;
  @override
  Widget build(BuildContext context) {
    final api = SocialApi(studio.backend.runFeature), colors = palette(context);
    return SocialFeed<SocialPlaylist>(
      bottom: onOpen == null ? 24 : dockClearance(studio.current != null),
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
        onTap: onOpen != null
            ? () => onOpen!(list)
            : () => openSocial(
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
    return ListenableBuilder(
      listenable: widget.studio,
      builder: (context, _) {
        final visible = songs.where(widget.studio.liked).toList();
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
                                      onAccountChanged:
                                          widget.studio.refreshLibrary,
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
      },
    );
  }
}
