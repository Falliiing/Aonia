import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import 'design.dart';
import 'social_widgets.dart';

class CoverLink extends StatefulWidget {
  const CoverLink({
    super.key,
    required this.title,
    required this.onOpen,
    required this.cover,
    required this.layout,
    this.selected,
  });
  final String title;
  final VoidCallback onOpen;
  final Widget cover;
  final Widget Function(Widget cover) layout;
  final bool? selected;
  @override
  State<CoverLink> createState() => _CoverLinkState();
}

class _CoverLinkState extends State<CoverLink> {
  bool hover = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => hover = true),
    onExit: (_) => setState(() => hover = false),
    child: SpringTap(
      label: widget.title,
      hint: false,
      hoverTint: false,
      selected: widget.selected,
      onTap: widget.onOpen,
      child: widget.layout(
        TweenAnimationBuilder<double>(
          duration: motionTime(context, 220),
          curve: cleanEase,
          tween: Tween(end: hover && !quiet(context) ? 1 : 0),
          builder: (_, value, child) => Transform.rotate(
            angle: -.038 * value,
            child: Transform.scale(scale: 1 + .055 * value, child: child),
          ),
          child: widget.cover,
        ),
      ),
    ),
  );
}

class ShelfTile extends StatelessWidget {
  const ShelfTile({
    super.key,
    required this.name,
    required this.image,
    required this.onOpen,
    this.caption = '',
  });
  final String name, caption;
  final String? image;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => CoverLink(
      title: name,
      onOpen: onOpen,
      cover: SocialImage(
        image,
        size: box.maxWidth - 10,
        person: false,
        radius: 19,
      ),
      layout: (art) => Padding(
        padding: const EdgeInsets.fromLTRB(5, 6, 5, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            art,
            const SizedBox(height: 9),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: type(15, weight: FontWeight.w600),
            ),
            if (caption.isNotEmpty)
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type(12, color: palette(context).muted),
              ),
          ],
        ),
      ),
    ),
  );
}

class CoverGrid extends StatelessWidget {
  const CoverGrid({
    super.key,
    required this.count,
    required this.item,
    this.captions = false,
  });
  final int count;
  final IndexedWidgetBuilder item;
  final bool captions;
  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, bounds) {
      const gap = 12.0;
      final columns = math.max(
        1,
        ((bounds.crossAxisExtent + gap) / 152).floor(),
      );
      final edge = (bounds.crossAxisExtent - gap * (columns - 1)) / columns;
      final scale = MediaQuery.textScalerOf(context);
      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: gap,
          mainAxisSpacing: 6,
          mainAxisExtent:
              edge +
              10 +
              scale.scale(15) * 2.5 +
              (captions ? scale.scale(12) * 1.3 : 0),
        ),
        itemCount: count,
        itemBuilder: item,
      );
    },
  );
}

class CoverShelf<T> extends StatefulWidget {
  const CoverShelf({
    super.key,
    required this.read,
    required this.empty,
    required this.tile,
    required this.bottom,
  });
  final Future<SocialPage<T>> Function() read;
  final Widget Function(T item, int index) tile;
  final String empty;
  final double bottom;
  @override
  State<CoverShelf<T>> createState() => _CoverShelfState<T>();
}

class _CoverShelfState<T> extends State<CoverShelf<T>> {
  late Future<SocialPage<T>> data = widget.read();
  Future<void> refresh() async {
    setState(() => data = widget.read());
    await data.then<void>((_) {}, onError: (_) {});
  }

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
          padding: EdgeInsets.fromLTRB(side, 8, side, widget.bottom),
          sliver: FutureBuilder<SocialPage<T>>(
            future: data,
            builder: (context, result) {
              final items = result.data?.items;
              if (!result.hasError && items != null && items.isNotEmpty) {
                return CoverGrid(
                  count: items.length,
                  captions: true,
                  item: (_, index) => widget.tile(items[index], index),
                );
              }
              return SliverToBoxAdapter(
                child: result.hasError
                    ? SocialNotice(socialError(result.error), onAction: refresh)
                    : items == null
                    ? const Center(child: GlassActivity())
                    : SocialNotice(widget.empty),
              );
            },
          ),
        ),
      ],
    );
  }
}
