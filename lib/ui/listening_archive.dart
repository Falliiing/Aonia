import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'record_widgets.dart';
import 'recent_history_actions.dart';
import 'social_post.dart';
import 'social_widgets.dart';

class ListeningArchive extends StatefulWidget {
  const ListeningArchive({super.key, required this.studio});
  final StudioController studio;
  @override
  State<ListeningArchive> createState() => _ListeningArchiveState();
}

class _ListeningArchiveState extends State<ListeningArchive> {
  late final api = SocialApi(widget.studio.backend.runFeature);
  int mode = 0;
  int revision = 0;
  String? historyOwner;
  Future<List<HeardTrack>> history() async {
    final uid = (await widget.studio.viewer)?.id;
    final rows = await api.footprints();
    historyOwner = uid;
    return uid == null ? rows : widget.studio.recentHistory.visible(uid, rows);
  }

  @override
  Widget build(BuildContext context) => FeatureFrame(
    name: '听歌档案',
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: ModeSelector(
            const ['听歌足迹', '唱片墙', '年度听歌记录'],
            mode,
            (value) => setState(() => mode = value),
          ),
        ),
        Expanded(
          child: softSwap(
            context,
            expand: true,
            child: switch (mode) {
              0 => _ArchiveSection<List<HeardTrack>>(
                key: ValueKey(('footprints', revision)),
                load: history,
                builder: (rows) {
                  if (rows.isEmpty) {
                    return const SocialNotice(
                      '暂无听歌足迹',
                      icon: CupertinoIcons.headphones,
                    );
                  }
                  final tracks = rows.map((row) => row.track).toList();
                  return ListenableBuilder(
                    listenable: widget.studio,
                    builder: (context, _) => ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final date = socialDate(rows[index].time);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (date.isNotEmpty &&
                                (index == 0 ||
                                    socialDate(rows[index - 1].time) != date))
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 12,
                                  bottom: 5,
                                ),
                                child: Text(
                                  date,
                                  style: mono(
                                    13,
                                    color: palette(context).muted,
                                  ),
                                ),
                              ),
                            TrackRow(
                              track: tracks[index],
                              order: index,
                              studio: widget.studio,
                              playlist: tracks,
                              onlineArt: true,
                              removal: historyOwner == null
                                  ? null
                                  : recentRemoval(
                                      context,
                                      widget.studio,
                                      historyOwner!,
                                      rows[index],
                                      () => setState(() => revision++),
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
              1 => _ArchiveSection<List<HeardAlbum>>(
                key: const ValueKey('record-wall'),
                load: api.records,
                builder: (rows) => rows.isEmpty
                    ? const SocialNotice(
                        '暂无最近听过的专辑',
                        icon: CupertinoIcons.music_albums,
                      )
                    : LayoutBuilder(
                        builder: (context, box) {
                          final columns = ((box.maxWidth - 26) / 156)
                              .floor()
                              .clamp(2, 5);
                          final width =
                              (box.maxWidth - 40 - (columns - 1) * 12) /
                              columns;
                          final caption =
                              MediaQuery.textScalerOf(context).scale(34) + 22;
                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: width + caption,
                                ),
                            itemCount: rows.length,
                            itemBuilder: (context, index) {
                              final album = rows[index];
                              return SpringTap(
                                label: '打开专辑 ${album.name}',
                                hint: false,
                                onTap: () => openSocial(
                                  context,
                                  FeatureFrame(
                                    name: album.name,
                                    child: _ArchiveSection<List<StudioTrack>>(
                                      load: () => api.albumSongs(album.id),
                                      builder: (songs) => songs.isEmpty
                                          ? const SocialNotice('专辑中暂无歌曲')
                                          : ListenableBuilder(
                                              listenable: widget.studio,
                                              builder: (context, _) =>
                                                  ListView.builder(
                                                    padding:
                                                        const EdgeInsets.all(
                                                          16,
                                                        ),
                                                    itemCount: songs.length,
                                                    itemBuilder:
                                                        (
                                                          context,
                                                          index,
                                                        ) => TrackRow(
                                                          track: songs[index],
                                                          order: index,
                                                          studio: widget.studio,
                                                          playlist: songs,
                                                          onlineArt: true,
                                                        ),
                                                  ),
                                            ),
                                    ),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SocialImage(
                                      album.cover,
                                      size: width,
                                      person: false,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      album.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: type(15, weight: FontWeight.w700),
                                    ),
                                    Text(
                                      album.artist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: type(
                                        12,
                                        color: palette(context).muted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
              _ => _AnnualShelf(api: api),
            },
          ),
        ),
      ],
    ),
  );
}

class _AnnualShelf extends StatefulWidget {
  const _AnnualShelf({required this.api});
  final SocialApi api;
  @override
  State<_AnnualShelf> createState() => _AnnualShelfState();
}

class _AnnualShelfState extends State<_AnnualShelf> {
  final current = DateTime.now().year;
  late int year = current - 1;
  late Future<List<ListeningYear>> years = widget.api.years();
  Future<ListeningYear?> read(int selected) async {
    try {
      final entry = (await years)
          .where((row) => row.year == selected)
          .firstOrNull;
      if (entry != null && entry.hasStats) return entry;
    } catch (_) {
      // Older annual reports are served independently of the footprint index.
    }
    return widget.api.yearDetail(selected);
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          RoundTool(
            label: '上一年',
            icon: CupertinoIcons.chevron_left,
            onTap: year <= 2017 ? null : () => setState(() => year--),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: softSwap(
              context,
              child: Text(
                '$year 年',
                key: ValueKey(year),
                style: type(25, weight: FontWeight.w700),
              ),
            ),
          ),
          RoundTool(
            label: '下一年',
            icon: CupertinoIcons.chevron_right,
            onTap: year >= current ? null : () => setState(() => year++),
          ),
        ],
      ),
      Expanded(
        child: softSwap(
          context,
          expand: true,
          child: _ArchiveSection<ListeningYear?>(
            key: ValueKey(year),
            load: () => read(year),
            builder: (row) => row == null
                ? const SocialNotice(
                    '该年度暂无可显示的听歌记录',
                    icon: CupertinoIcons.calendar,
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (row.duration != null)
                        StudioRow(
                          title: row.duration!,
                          detail: '年度听歌时长',
                          leading: const Icon(CupertinoIcons.headphones),
                        ),
                      if (row.songs != null)
                        StudioRow(
                          title: '${row.songs} 首',
                          detail: '听过的歌曲',
                          leading: const Icon(CupertinoIcons.music_note_2),
                        ),
                      if (row.days != null)
                        StudioRow(
                          title: '${row.days} 天',
                          detail: '有音乐相伴',
                          leading: const Icon(CupertinoIcons.calendar),
                        ),
                      if (row.topSong.isNotEmpty)
                        StudioRow(
                          title: row.topSong,
                          detail: '年度单曲',
                          leading: const Icon(CupertinoIcons.star),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    ],
  );
}

class _ArchiveSection<T> extends StatefulWidget {
  const _ArchiveSection({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(T value) builder;
  @override
  State<_ArchiveSection<T>> createState() => _ArchiveSectionState<T>();
}

class _ArchiveSectionState<T> extends State<_ArchiveSection<T>> {
  late Future<T> future = widget.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, result) => softSwap(
      context,
      expand: true,
      child: result.connectionState != ConnectionState.done
          ? const Center(child: GlassActivity())
          : result.hasError
          ? Center(
              child: SocialNotice(
                socialError(result.error),
                onAction: () => setState(() => future = widget.load()),
              ),
            )
          : KeyedSubtree(
              key: const ValueKey('archive-data'),
              child: widget.builder(result.data as T),
            ),
    ),
  );
}
