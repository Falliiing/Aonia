import 'package:cupertino_ui/cupertino_ui.dart';

import '../features/social.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'feature_layout.dart';
import 'glass_popover.dart';
import 'nav_follower.dart';
import 'sidebar_chrome.dart';
import 'water_scene.dart';
import 'social_profile.dart';
import 'social_widgets.dart';

Future<void> createPlaylist(
  BuildContext context,
  StudioController studio,
  Rect anchor,
) async {
  var draft = '';
  final name = await glassPopover<String>(
    context,
    anchor,
    title: '新建私密歌单',
    builder: (context) => StatefulBuilder(
      builder: (context, update) => Column(
        children: [
          GlassInput(
            placeholder: '歌单名称',
            decoration: fieldDecoration(context),
            onChanged: (value) => update(() => draft = value),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) Navigator.pop(context, value.trim());
            },
          ),
          const SizedBox(height: 10),
          ActionPill(
            '创建',
            primary: true,
            onTap: draft.trim().isEmpty
                ? null
                : () => Navigator.pop(context, draft.trim()),
          ),
        ],
      ),
    ),
  );
  if (name == null) return;
  try {
    await SocialApi(studio.backend.runFeature).createList(name);
    studio.refreshLibrary();
    studio.notifyUser('已创建歌单');
  } catch (error) {
    studio.notifyUser(socialError(error));
  }
}

Future<bool> deletePlaylist(
  BuildContext context,
  StudioController studio,
  SocialPlaylist list,
  String uid,
) async {
  if (!list.deletableBy(uid) ||
      !await confirmFeature(context, '删除「${list.name}」')) {
    return false;
  }
  try {
    await SocialApi(studio.backend.runFeature).deleteList(list, uid);
    studio.refreshLibrary();
    studio.notifyUser('已删除歌单');
    return true;
  } catch (error) {
    studio.notifyUser(socialError(error));
    return false;
  }
}

Future<void> addToPlaylist(
  BuildContext context,
  StudioController studio,
  StudioTrack song,
  Rect anchor,
) async {
  try {
    final library = await studio.library, uid = library.viewer?.id;
    if (!context.mounted) return;
    if (uid == null) {
      studio.notifyUser('请先登录网易云');
      return;
    }
    final own = library.lists.where((list) => list.writableBy(uid));
    final list = await glassPopover<SocialPlaylist>(
      context,
      anchor,
      title: '添加到歌单',
      builder: (context) => Column(
        children: [
          for (final list in own)
            MenuLine(
              list.name,
              CupertinoIcons.music_note_list,
              () => Navigator.pop(context, list),
            ),
          if (own.isEmpty) const SocialNotice('暂无可添加的歌单'),
        ],
      ),
    );
    if (list == null) return;
    await SocialApi(studio.backend.runFeature).addSong(list, uid, song);
    studio.refreshLibrary();
    studio.notifyUser('已添加到「${list.name}」');
  } catch (error) {
    studio.notifyUser(socialError(error));
  }
}

class PlaylistSidebar extends StatelessWidget {
  const PlaylistSidebar({
    super.key,
    required this.studio,
    this.onOpen,
    this.active,
    this.scene,
  });
  final StudioController studio;
  final ValueChanged<SocialPlaylist>? onOpen;
  final String? active;
  final WaterSceneLink? scene;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: studio.libraryRevision,
    builder: (context, revision, _) => FutureBuilder(
      future: studio.library,
      builder: (context, result) {
        final library = result.data,
            lists = library?.lists ?? const <SocialPlaylist>[],
            uid = library?.viewer?.id,
            colors = palette(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 13, right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '我的歌单',
                      style: type(
                        12,
                        weight: FontWeight.w600,
                        color: colors.muted,
                      ),
                    ),
                  ),
                  if (uid != null)
                    Builder(
                      builder: (button) => RoundTool(
                        label: '新建歌单',
                        icon: CupertinoIcons.plus,
                        size: 34,
                        iconSize: 16,
                        onTap: () =>
                            createPlaylist(context, studio, anchorRect(button)),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: softSwap(
                context,
                expand: true,
                child: result.hasError
                    ? SocialNotice(
                        socialError(result.error),
                        onAction: studio.refreshLibrary,
                      )
                    : library == null
                    ? const Center(child: GlassActivity())
                    : uid == null
                    ? Center(
                        child: Text(
                          '登录后查看歌单',
                          style: type(13, color: colors.muted),
                        ),
                      )
                    : lists.isEmpty
                    ? const SocialNotice('暂无歌单')
                    : _PlaylistRows(
                        key: ValueKey(uid),
                        scene: scene,
                        count: lists.length,
                        selection: lists.indexWhere(
                          (list) => list.id == active,
                        ),
                        itemBuilder: (context, index) {
                          final list = lists[index];
                          void open() {
                            if (onOpen != null) {
                              onOpen!(list);
                              return;
                            }
                            openSocial(
                              context,
                              SocialPlaylistPage(
                                studio: studio,
                                playlist: list,
                              ),
                            );
                          }

                          Future<void> menu(Offset point) async {
                            final action = await glassPopover<String>(
                              context,
                              point & Size.zero,
                              title: list.name,
                              builder: (context) => Column(
                                children: [
                                  MenuLine(
                                    '打开歌单',
                                    CupertinoIcons.music_note_list,
                                    () => Navigator.pop(context, 'open'),
                                  ),
                                  if (list.deletableBy(uid))
                                    MenuLine(
                                      '删除歌单',
                                      CupertinoIcons.trash,
                                      () => Navigator.pop(context, 'delete'),
                                      destructive: true,
                                    ),
                                ],
                              ),
                            );
                            if (!context.mounted) return;
                            if (action == 'open') open();
                            if (action == 'delete') {
                              await deletePlaylist(context, studio, list, uid);
                            }
                          }

                          return GestureDetector(
                            key: ValueKey(list.id),
                            onSecondaryTapUp: (details) =>
                                menu(details.globalPosition),
                            onLongPressStart: (details) =>
                                menu(details.globalPosition),
                            child: SpringTap(
                              key: ValueKey('sidebar-list-${list.id}'),
                              label: list.name,
                              selected: active == list.id,
                              onTap: open,
                              hint: false,
                              radius: 16,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                ),
                                child: Row(
                                  children: [
                                    SocialImage(
                                      list.cover,
                                      size: 32,
                                      radius: 9,
                                      person: false,
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        list.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: type(13, color: colors.ink),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _PlaylistRows extends StatefulWidget {
  const _PlaylistRows({
    super.key,
    required this.count,
    this.scene,
    required this.selection,
    required this.itemBuilder,
  });
  final int count, selection;
  final WaterSceneLink? scene;
  final IndexedWidgetBuilder itemBuilder;
  @override
  State<_PlaylistRows> createState() => _PlaylistRowsState();
}

class _PlaylistRowsState extends State<_PlaylistRows>
    with SingleTickerProviderStateMixin {
  final scroll = ScrollController();
  late final position = NavFollower(
    this,
    widget.selection.clamp(0, widget.count - 1).toDouble(),
  );
  late final motion = Listenable.merge([scroll, position]);
  @override
  void didUpdateWidget(_PlaylistRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selection >= 0 && widget.selection != oldWidget.selection) {
      final next = widget.selection.toDouble();
      if (oldWidget.selection < 0 || quiet(context)) {
        position.jumpTo(next);
      } else {
        position.aim(next, tracking: true);
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (quiet(context) && widget.selection >= 0) {
      position.jumpTo(widget.selection.toDouble());
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pitch = (MediaQuery.textScalerOf(context).scale(14) + 27).clamp(
      44.0,
      80.0,
    );
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: motion,
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: widget.selection < 0 ? 0 : 1,
                duration: motionTime(context, 150),
                child: RailSelection(
                  scene: widget.selection >= 0 ? widget.scene : null,
                  movement: motion,
                ),
              ),
            ),
            builder: (context, child) => Positioned(
              key: const ValueKey('playlist-indicator'),
              top:
                  5 +
                  pitch * position.value -
                  (scroll.hasClients ? scroll.offset : 0),
              height: pitch - 4,
              left: 2,
              right: 2,
              child: child!,
            ),
          ),
          ListView.builder(
            controller: scroll,
            primary: false,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
            itemExtent: pitch,
            itemCount: widget.count,
            itemBuilder: widget.itemBuilder,
          ),
        ],
      ),
    );
  }
}
