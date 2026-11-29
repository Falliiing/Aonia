import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/controller.dart';
import '../studio/track.dart';
import 'cloud_pages.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'record_widgets.dart';

class ListeningPage extends StatelessWidget {
  const ListeningPage({
    super.key,
    required this.studio,
    required this.index,
    required this.onBrowse,
    required this.onLibrary,
    required this.onDiscovery,
  });
  final StudioController studio;
  final int index;
  final ValueChanged<int> onBrowse;
  final VoidCallback onLibrary, onDiscovery;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final side = pageInset(bounds.maxWidth), colors = palette(context);
      final sleeve = Column(
        children: [
          FeatureSleeve(index: index, onBrowse: onBrowse, studio: studio),
          const SizedBox(height: 12),
          AlbumDots(index, sessions.length),
        ],
      );
      final tracks = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('地表来信', trailing: SmallLabel('EP · 3 首')),
          const SizedBox(height: 8),
          for (final (order, song) in sessions.indexed)
            TrackRow(
              track: song,
              order: order,
              studio: studio,
              playlist: sessions,
            ),
        ],
      );
      final collection = DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          child: Column(
            children: [
              StudioRow(
                key: const ValueKey('open-library'),
                title: '本机曲库',
                leading: Icon(
                  CupertinoIcons.music_albums,
                  color: colors.accent,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SmallLabel('${studio.tracks.length} 首'),
                    const SizedBox(width: 8),
                    Icon(
                      CupertinoIcons.chevron_forward,
                      color: colors.muted,
                      size: 14,
                    ),
                  ],
                ),
                onTap: onLibrary,
              ),
              StudioRow(
                key: const ValueKey('open-discovery'),
                title: '推荐歌单',
                leading: Icon(
                  CupertinoIcons.dot_radiowaves_left_right,
                  color: colors.accent,
                ),
                onTap: onDiscovery,
              ),
            ],
          ),
        ),
      );
      final wide = bounds.maxWidth >= 800;
      return ListView(
        key: const PageStorageKey('listening-room'),
        padding: EdgeInsets.fromLTRB(
          side,
          14,
          side,
          dockClearance(studio.current != null),
        ),
        children: [
          Semantics(
            header: true,
            child: Text('唱片室', style: type(34, weight: FontWeight.w800)),
          ),
          const SizedBox(height: 16),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: sleeve),
                const SizedBox(width: 32),
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [tracks, const SizedBox(height: 22), collection],
                  ),
                ),
              ],
            )
          else ...[
            sleeve,
            const SizedBox(height: 19),
            tracks,
            const SizedBox(height: 20),
            collection,
          ],
        ],
      );
    },
  );
}

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key, required this.studio});
  final StudioController studio;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: studio,
    builder: (context, _) => FeatureFrame(
      name: '本机曲库',
      trailing: RoundTool(
        key: const ValueKey('library-import'),
        label: '导入音乐',
        icon: CupertinoIcons.plus,
        fill: palette(context).surface,
        onTap: studio.importing ? null : studio.importAudio,
      ),
      child: _CollectionList(
        studio: studio,
        tracks: studio.tracks,
        empty: EmptyShelf(
          icon: CupertinoIcons.music_albums,
          text: '还没有本地音乐',
          action: '导入音乐',
          onTap: studio.importing ? null : studio.importAudio,
        ),
      ),
    ),
  );
}

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key, required this.studio});
  final StudioController studio;
  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  int source = 0;
  @override
  Widget build(BuildContext context) {
    final side = pageInset(MediaQuery.sizeOf(context).width);
    return ListenableBuilder(
      listenable: widget.studio,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(side, 14, side, 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                ModeSelector(
                  const ['本机', '网易云'],
                  source,
                  (value) => setState(() => source = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: softSwap(
              context,
              expand: true,
              child: source == 1
                  ? CloudLikesPage(studio: widget.studio)
                  : _CollectionList(
                      studio: widget.studio,
                      tracks: widget.studio.favorites,
                      bottom: 28,
                      empty: const EmptyShelf(
                        icon: CupertinoIcons.heart,
                        text: '还没有喜欢的歌曲',
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectionList extends StatefulWidget {
  const _CollectionList({
    required this.studio,
    required this.tracks,
    required this.empty,
    this.bottom = 30,
  });
  final StudioController studio;
  final List<StudioTrack> tracks;
  final Widget empty;
  final double bottom;
  @override
  State<_CollectionList> createState() => _CollectionListState();
}

class _CollectionListState extends State<_CollectionList> {
  var list = GlobalKey<AnimatedListState>();
  int count(List<StudioTrack> tracks) => tracks.isEmpty ? 1 : tracks.length;
  Widget row(_CollectionList model, int index) => model.tracks.isEmpty
      ? model.empty
      : TrackRow(
          key: ValueKey(model.tracks[index].id),
          track: model.tracks[index],
          order: index,
          studio: model.studio,
          playlist: model.tracks,
        );
  Widget transition(Widget child, Animation<double> animation) =>
      SizeTransition(
        sizeFactor: animation,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: animation, child: child),
      );
  @override
  void didUpdateWidget(_CollectionList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.tracks, after = widget.tracks;
    if (identical(before, after) || before.isEmpty && after.isEmpty) return;
    var prefix = 0, suffix = 0;
    while (prefix < before.length &&
        prefix < after.length &&
        before[prefix].id == after[prefix].id) {
      prefix++;
    }
    while (suffix < before.length - prefix &&
        suffix < after.length - prefix &&
        before[before.length - 1 - suffix].id ==
            after[after.length - 1 - suffix].id) {
      suffix++;
    }
    final removed = count(before) - prefix - suffix,
        added = count(after) - prefix - suffix;
    if (removed + added == 0) return;
    if (quiet(context) || removed + added > 16 || list.currentState == null) {
      list = GlobalKey<AnimatedListState>();
      return;
    }
    for (var index = prefix + removed - 1; index >= prefix; index--) {
      final old = row(oldWidget, index);
      list.currentState!.removeItem(
        index,
        (_, animation) => ExcludeSemantics(
          child: IgnorePointer(child: transition(old, animation)),
        ),
        duration: const Duration(milliseconds: 160),
      );
    }
    list.currentState!.insertAllItems(
      prefix,
      added,
      duration: const Duration(milliseconds: 190),
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = widget;
    return softSwap(
      context,
      expand: true,
      child: AnimatedList(
        key: list,
        padding: EdgeInsets.fromLTRB(20, 8, 20, widget.bottom),
        initialItemCount: count(widget.tracks),
        itemBuilder: (context, index, animation) =>
            transition(row(model, index), animation),
      ),
    );
  }
}
