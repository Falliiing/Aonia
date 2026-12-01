import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'cover_shelf.dart';
import 'feature_account.dart';
import 'record_widgets.dart';
import 'social_profile.dart';
import 'social_widgets.dart';
import 'feature_layout.dart';
import 'tilt_surface.dart';

class RecommendationPage extends StatefulWidget {
  const RecommendationPage({
    super.key,
    required this.studio,
    this.onOpenFm,
    this.showHeading = true,
  });
  final StudioController studio;
  final bool showHeading;
  final VoidCallback? onOpenFm;
  @override
  State<RecommendationPage> createState() => _RecommendationPageState();
}

class _RecommendationPageState extends State<RecommendationPage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  late Future<bool> account;
  late Future<({List<SocialPlaylist> items, bool daily})> playlists;
  late Future<({List<StudioTrack> items, bool daily})> songs;
  bool startingFm = false;
  Future<void> startFm() async {
    if (startingFm) return;
    setState(() => startingFm = true);
    final studio = widget.studio;
    try {
      if (await studio.viewer == null) {
        if (!mounted) return;
        await openSocial(
          context,
          QrAccountPage(
            call: studio.backend.runFeature,
            onAccountChanged: studio.refreshAccount,
          ),
        );
        if (!mounted || await studio.viewer == null) return;
        if (mounted) setState(request);
      }
      if (!mounted) return;
      if (studio.privateFm && studio.current != null) {
        await studio.toggle(studio.current!, studio.queue, fm: true);
      } else {
        final batch = await api.privateFm();
        if (!mounted) return;
        if (batch.isEmpty) {
          studio.notifyUser('暂时没有 FM 推荐');
          return;
        }
        await studio.play(batch.first, batch, fm: true);
      }
    } catch (error) {
      studio.notifyUser(socialError(error));
    } finally {
      if (mounted) setState(() => startingFm = false);
    }
  }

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
    final colors = palette(context), studio = widget.studio;
    final fmTrack = studio.privateFm ? studio.current : null;
    Widget inset(Widget child) => SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: side),
      sliver: child,
    );
    return CustomScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        GlassRefresh(onRefresh: refresh),
        inset(
          SliverList.list(
            children: [
              if (widget.showHeading) ...[
                Text('推荐', style: type(32, weight: FontWeight.w700)),
                const SizedBox(height: 12),
              ],
              TiltSurface(
                angle: .035,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.accentWash,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: SpringTap(
                            key: const ValueKey('recommend-fm'),
                            label: '个人心动，私人 FM',
                            hint: false,
                            hoverTint: false,
                            onTap:
                                widget.onOpenFm ??
                                (startingFm ? null : startFm),
                            child: Row(
                              children: [
                                if (fmTrack != null)
                                  RecordArt(
                                    fmTrack,
                                    backend: studio.backend,
                                    size: 62,
                                    online: true,
                                  )
                                else
                                  Container(
                                    width: 62,
                                    height: 62,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: colors.surface.withValues(
                                        alpha: .7,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.heart_fill,
                                      size: 32,
                                      color: colors.accent,
                                    ),
                                  ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '个人心动',
                                        style: type(
                                          23,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        fmTrack == null
                                            ? '私人 FM'
                                            : fmTrack.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: type(14, color: colors.muted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (startingFm)
                          const GlassActivity()
                        else
                          RoundTool(
                            label: studio.privateFm && studio.playing
                                ? '暂停私人 FM'
                                : '播放私人 FM',
                            onTap: startFm,
                            icon: studio.privateFm && studio.playing
                                ? CupertinoIcons.pause_circle_fill
                                : CupertinoIcons.play_circle_fill,
                            iconSize: 36,
                            color: colors.accent,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 23),
            ],
          ),
        ),
        inset(
          FutureBuilder(
            future: songs,
            builder: (context, result) {
              final data = result.data;
              final count = data?.items.length ?? 0;
              return SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SectionTitle(
                        data?.daily == true ? '每日推荐' : '推荐新歌',
                      ),
                    ),
                  ),
                  if (data == null || count == 0)
                    SliverToBoxAdapter(
                      child: data == null
                          ? pending(result)
                          : const SocialNotice('暂无推荐歌曲'),
                    )
                  else
                    SliverList.builder(
                      itemCount: count,
                      itemBuilder: (_, index) => TrackRow(
                        key: ValueKey(data.items[index].id),
                        track: data.items[index],
                        order: index,
                        studio: studio,
                        playlist: data.items,
                        onlineArt: true,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        inset(
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 4),
              child: SectionTitle(
                '推荐歌单',
                trailing: RoundTool(
                  key: const ValueKey('open-discovery'),
                  label: '更多歌单',
                  icon: CupertinoIcons.chevron_forward,
                  onTap: () => openSocial(
                    context,
                    FeatureFrame(
                      name: '推荐歌单',
                      child: CloudDiscoveryPage(studio: studio),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        inset(
          FutureBuilder(
            future: playlists,
            builder: (context, result) {
              final items = result.data?.items;
              if (items == null || items.isEmpty) {
                return SliverToBoxAdapter(
                  child: items == null
                      ? pending(result)
                      : const SocialNotice('暂无推荐歌单'),
                );
              }
              return CoverGrid(
                count: items.length,
                item: (_, index) {
                  final list = items[index];
                  return ShelfTile(
                    key: ValueKey('recommended-list-${list.id}'),
                    name: list.name,
                    image: list.cover,
                    onOpen: () => openSocial(
                      context,
                      SocialPlaylistPage(studio: studio, playlist: list),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SliverToBoxAdapter(
          child: SizedBox(height: dockClearance(studio.current != null)),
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
    final api = SocialApi(studio.backend.runFeature);
    return CoverShelf<SocialPlaylist>(
      bottom: onOpen == null ? 24 : dockClearance(studio.current != null),
      read: () => charts ? api.charts() : api.recommendations(),
      empty: charts ? '暂无排行榜' : '暂无推荐歌单',
      tile: (list, index) => ShelfTile(
        key: ValueKey('online-playlist-${list.id}'),
        name: list.name,
        image: list.cover,
        caption: list.count > 0 ? '${list.count} 首' : '',
        onOpen: onOpen != null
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
          : await widget.studio.favoriteTracks(viewer.id);
      if (!mounted || serial != generation) return;
      guest = viewer == null;
      songs = incoming;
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
                                          widget.studio.refreshAccount,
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
