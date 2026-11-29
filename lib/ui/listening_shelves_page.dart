import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'cloud_pages.dart';
import 'design.dart';
import 'feature_account.dart';
import 'record_widgets.dart';
import 'room_destination.dart';
import 'social_widgets.dart';

class ListeningShelvesPage extends StatefulWidget {
  const ListeningShelvesPage({
    super.key,
    required this.destination,
    required this.studio,
    required this.onPlaylist,
  });
  final RoomDestination destination;
  final StudioController studio;
  final ValueChanged<SocialPlaylist> onPlaylist;
  @override
  State<ListeningShelvesPage> createState() => _ListeningShelvesPageState();
}

class _ListeningShelvesPageState extends State<ListeningShelvesPage> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  PodcastStation? station;
  @override
  Widget build(BuildContext context) {
    final dest = widget.destination,
        studio = widget.studio,
        currentStation = station;
    final side = pageInset(MediaQuery.sizeOf(context).width);
    final bottom = dockClearance(studio.current != null);
    Widget tracks(
      Future<SocialPage<StudioTrack>> Function(int offset) read,
      String empty, [
      String? id,
    ]) => SocialFeed<StudioTrack>(
      key: ValueKey(id ?? dest),
      bottom: bottom,
      load: (offset, _) => read(offset),
      identity: (track) => track.id,
      empty: empty,
      row: (track, tracks) => TrackRow(
        track: track,
        order: tracks.indexOf(track),
        studio: studio,
        playlist: tracks,
        onlineArt: true,
      ),
    );
    Widget body() => switch (dest) {
      RoomDestination.charts => CloudChartsPage(
        studio: studio,
        onOpen: widget.onPlaylist,
      ),
      RoomDestination.podcasts =>
        currentStation != null
            ? tracks(
                (offset) => api.episodes(currentStation, offset),
                '这个播客暂无节目',
                currentStation.id,
              )
            : SocialFeed<PodcastStation>(
                key: const ValueKey('podcast-stations'),
                bottom: bottom,
                load: (_, _) => api.podcastStations(),
                identity: (station) => station.id,
                empty: '暂无推荐播客',
                row: (station, _) => StudioRow(
                  key: ValueKey('podcast-${station.id}'),
                  title: station.name,
                  detail: station.host,
                  leading: SocialImage(
                    station.cover,
                    size: 54,
                    person: false,
                    radius: 14,
                  ),
                  trailing: Icon(
                    CupertinoIcons.chevron_forward,
                    size: 15,
                    color: palette(context).muted,
                  ),
                  onTap: () => setState(() => this.station = station),
                ),
              ),
      _ => ValueListenableBuilder(
        valueListenable: studio.libraryRevision,
        builder: (context, revision, _) => FutureBuilder<SocialUser?>(
          key: ValueKey(revision),
          future: studio.viewer,
          builder: (context, result) => softSwap(
            context,
            expand: true,
            child: result.connectionState != ConnectionState.done
                ? const Center(child: GlassActivity())
                : result.hasError
                ? Center(
                    child: SocialNotice(
                      socialError(result.error),
                      onAction: studio.refreshLibrary,
                    ),
                  )
                : result.data == null
                ? Center(
                    child: SocialNotice(
                      '登录后查看${dest == RoomDestination.fm ? "私人 FM" : dest.label}',
                      icon: dest.item.$1,
                      label: '扫码登录',
                      onAction: () => openSocial(
                        context,
                        QrAccountPage(
                          call: studio.backend.runFeature,
                          onAccountChanged: studio.refreshLibrary,
                        ),
                      ),
                    ),
                  )
                : switch (dest) {
                    RoomDestination.fm => _PrivateFm(studio: studio, api: api),
                    RoomDestination.recent => tracks(
                      (_) => api.recentTracks(),
                      '还没有播放记录',
                    ),
                    RoomDestination.cloud => tracks(
                      api.cloudTracks,
                      '音乐云盘里还没有歌曲',
                    ),
                    _ => throw StateError('Not a listening shelf: $dest'),
                  },
          ),
        ),
      ),
    };
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(side, 12, side, 7),
          child: Row(
            children: [
              if (currentStation != null) ...[
                RoundTool(
                  label: '返回播客',
                  icon: CupertinoIcons.chevron_back,
                  size: 36,
                  onTap: () => setState(() => station = null),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: softSwap(
                  context,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    currentStation?.name ??
                        (dest == RoomDestination.fm ? '私人 FM' : dest.label),
                    key: ValueKey(currentStation?.id ?? dest),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(30, weight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: softSwap(context, expand: true, child: body())),
      ],
    );
  }
}

class _PrivateFm extends StatefulWidget {
  const _PrivateFm({required this.studio, required this.api});
  final StudioController studio;
  final SocialApi api;
  @override
  State<_PrivateFm> createState() => _PrivateFmState();
}

class _PrivateFmState extends State<_PrivateFm> {
  late Future<List<StudioTrack>> batch = widget.api.privateFm();
  void refresh() => setState(() {
    batch = widget.api.privateFm();
  });
  @override
  Widget build(BuildContext context) => FutureBuilder<List<StudioTrack>>(
    future: batch,
    builder: (context, snapshot) {
      final tracks = snapshot.data, studio = widget.studio;
      final side = pageInset(MediaQuery.sizeOf(context).width);
      return softSwap(
        context,
        expand: true,
        child: snapshot.hasError
            ? Center(
                child: SocialNotice(
                  socialError(snapshot.error),
                  onAction: refresh,
                ),
              )
            : tracks == null
            ? const Center(child: GlassActivity())
            : tracks.isEmpty
            ? Center(child: SocialNotice('暂时没有 FM 推荐', onAction: refresh))
            : ListView(
                key: const ValueKey('fm-batch'),
                padding: EdgeInsets.fromLTRB(
                  side,
                  18,
                  side,
                  dockClearance(studio.current != null),
                ),
                children: [
                  Row(
                    children: [
                      softSwap(
                        context,
                        child: RecordArt(
                          tracks.first,
                          key: ValueKey(tracks.first.id),
                          backend: studio.backend,
                          online: true,
                          size: 108,
                          radius: 22,
                        ),
                      ),
                      const SizedBox(width: 17),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tracks.first.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: type(21, weight: FontWeight.w700),
                            ),
                            Text(
                              tracks.first.credit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type(14, color: palette(context).muted),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                RoundTool(
                                  label: '播放这组推荐',
                                  key: const ValueKey('fm-play'),
                                  icon: CupertinoIcons.play_fill,
                                  fill: palette(context).ink,
                                  color: palette(context).surface,
                                  size: 36,
                                  iconSize: 17,
                                  onTap: () =>
                                      studio.play(tracks.first, tracks),
                                ),
                                const SizedBox(width: 6),
                                RoundTool(
                                  label: '换一批',
                                  key: const ValueKey('fm-refresh'),
                                  icon: CupertinoIcons.refresh,
                                  size: 36,
                                  iconSize: 17,
                                  onTap:
                                      snapshot.connectionState ==
                                          ConnectionState.done
                                      ? refresh
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 23),
                  const SectionTitle('本次推荐'),
                  for (final (index, song) in tracks.indexed)
                    TrackRow(
                      track: song,
                      order: index,
                      studio: studio,
                      playlist: tracks,
                      onlineArt: true,
                    ),
                ],
              ),
      );
    },
  );
}
