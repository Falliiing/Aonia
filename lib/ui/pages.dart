import 'package:material_ui/material_ui.dart';

import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'record_widgets.dart';

class StudioPage extends StatelessWidget {
  const StudioPage({
    super.key,
    required this.page,
    required this.studio,
    required this.feature,
    required this.onBrowse,
    required this.onLibrary,
    required this.onImport,
  });
  final int page, feature;
  final StudioController studio;
  final ValueChanged<int> onBrowse;
  final VoidCallback onLibrary, onImport;
  @override
  Widget build(BuildContext context) {
    final home = page == 0, library = page == 1;
    final list = library ? studio.tracks : studio.favorites;
    final width = MediaQuery.sizeOf(context).width;
    final side = width < 600 ? 20.0 : 36.0;
    final heading = ['唱片室', '本机曲库', '我喜欢的'][page];
    final labels = ['LISTENING ROOM', 'LOCAL LIBRARY', 'FAVORITES'];
    final bottom = studio.current == null ? 105.0 : 172.0;
    return CustomScrollView(
      key: PageStorageKey('scroll-$page'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(side, 18, side, 18),
          sliver: SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SmallLabel(labels[page]),
                      const SizedBox(height: 5),
                      Text(
                        heading,
                        style: type(
                          width < 600 ? 32 : 40,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!home)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: SmallLabel('${list.length} 首'),
                  ),
              ],
            ),
          ),
        ),
        if (home)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: side),
            sliver: SliverToBoxAdapter(
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final sleeve = FeatureSleeve(
                    index: feature,
                    onBrowse: onBrowse,
                    studio: studio,
                  );
                  final records = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(
                        '地表来信',
                        trailing: const SmallLabel('EP  /  03'),
                      ),
                      const SizedBox(height: 8),
                      for (final (index, track) in sessions.indexed)
                        TrackRow(
                          track: track,
                          order: index,
                          studio: studio,
                          playlist: sessions,
                          compact:
                              bounds.maxWidth >= 790 && bounds.maxWidth < 940,
                        ),
                    ],
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (bounds.maxWidth >= 790)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 64, child: sleeve),
                            const SizedBox(width: 32),
                            Expanded(flex: 36, child: records),
                          ],
                        )
                      else ...[
                        sleeve,
                        const SizedBox(height: 24),
                        records,
                      ],
                      const SizedBox(height: 24),
                      _LibraryLink(
                        count: studio.tracks.length,
                        onTap: onLibrary,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        if (!home)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: side),
            sliver: _ShelfRows(
              tracks: list,
              studio: studio,
              empty: EmptyShelf(
                icon: library
                    ? Icons.library_music_outlined
                    : Icons.favorite_border_rounded,
                text: library ? '还没有本地音乐' : '还没有喜欢的歌曲',
                action: library ? '导入音乐' : null,
                onTap: library && !studio.importing ? onImport : null,
              ),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: bottom)),
      ],
    );
  }
}

class _ShelfRows extends StatefulWidget {
  const _ShelfRows({
    required this.tracks,
    required this.studio,
    required this.empty,
  });
  final List<StudioTrack> tracks;
  final StudioController studio;
  final Widget empty;
  @override
  State<_ShelfRows> createState() => _ShelfRowsState();
}

class _ShelfRowsState extends State<_ShelfRows> {
  var _list = GlobalKey<SliverAnimatedListState>();
  int _count(List<StudioTrack> tracks) => tracks.isEmpty ? 1 : tracks.length;

  Widget _row(_ShelfRows shelf, int index) => shelf.tracks.isEmpty
      ? shelf.empty
      : TrackRow(
          key: ValueKey(shelf.tracks[index].id),
          track: shelf.tracks[index],
          order: index,
          studio: shelf.studio,
          playlist: shelf.tracks,
        );

  Widget _transition(Widget child, Animation<double> animation) {
    final progress = animation.drive(CurveTween(curve: cleanEase));
    return SizeTransition(
      sizeFactor: progress,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: progress, child: child),
    );
  }

  @override
  void didUpdateWidget(_ShelfRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.tracks, next = widget.tracks;
    if (identical(old, next)) return;
    var prefix = 0, suffix = 0;
    while (prefix < old.length &&
        prefix < next.length &&
        old[prefix].id == next[prefix].id) {
      prefix++;
    }
    while (suffix < old.length - prefix &&
        suffix < next.length - prefix &&
        old[old.length - suffix - 1].id == next[next.length - suffix - 1].id) {
      suffix++;
    }
    if (old.isEmpty && next.isEmpty) return;
    final removed = _count(old) - prefix - suffix;
    final added = _count(next) - prefix - suffix;
    if (removed + added == 0) return;
    if (quiet(context) || removed + added > 16) {
      _list = GlobalKey<SliverAnimatedListState>();
      return;
    }
    final state = _list.currentState!;
    for (var index = prefix + removed - 1; index >= prefix; index--) {
      final outgoing = _row(oldWidget, index);
      state.removeItem(
        index,
        (context, animation) => ExcludeSemantics(
          child: IgnorePointer(child: _transition(outgoing, animation)),
        ),
        duration: const Duration(milliseconds: 160),
      );
    }
    state.insertAllItems(
      prefix,
      added,
      duration: const Duration(milliseconds: 190),
    );
  }

  @override
  Widget build(BuildContext context) => SliverAnimatedList(
    key: _list,
    initialItemCount: _count(widget.tracks),
    itemBuilder: (context, index, animation) =>
        _transition(_row(widget, index), animation),
  );
}

class _LibraryLink extends StatelessWidget {
  const _LibraryLink({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SpringTap(
    label: '打开本机曲库',
    onTap: onTap,
    hint: false,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xffeaf0e5),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          const Icon(Icons.library_music_outlined, size: 24, color: pine),
          const SizedBox(width: 13),
          Expanded(
            child: Text('本机曲库', style: type(16, weight: FontWeight.w700)),
          ),
          SmallLabel('$count 首'),
          const SizedBox(width: 10),
          const Icon(Icons.arrow_forward_rounded, size: 18, color: pine),
        ],
      ),
    ),
  );
}
