import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'cloud_art.dart';
import 'song_tools.dart';
import 'liquid_surface.dart';
import 'sheets.dart';
import 'glass_popover.dart';
import 'full_player.dart';
import 'social_widgets.dart';
import 'song_comments.dart';
import 'water_scene.dart';

class RecordArt extends StatefulWidget {
  const RecordArt(
    this.track, {
    super.key,
    required this.backend,
    this.online = false,
    this.size = 50,
    this.radius = 15,
  });
  final StudioTrack track;
  final StudioBackend backend;
  final bool online;
  final double size, radius;
  @override
  State<RecordArt> createState() => _RecordArtState();
}

class _RecordArtState extends State<RecordArt> {
  Future<Uri?> _resolve() =>
      widget.backend.artwork(widget.track, online: widget.online);
  late Future<Uri?>? _file = _resolve();
  @override
  void didUpdateWidget(RecordArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != widget.track.id ||
        oldWidget.track.art != widget.track.art ||
        oldWidget.online != widget.online ||
        oldWidget.backend != widget.backend) {
      _file = _resolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final placeholder = ColoredBox(
      color: colors.fill,
      child: Center(
        child: Icon(
          CupertinoIcons.double_music_note,
          color: colors.muted,
          size: widget.size * .43,
        ),
      ),
    );
    final pixels = (widget.size * MediaQuery.devicePixelRatioOf(context))
        .ceil()
        .clamp(48, 1200);
    Widget from(ImageProvider provider, {Widget? fallback}) => Image(
      image: ResizeImage.resizeIfNeeded(pixels, null, provider),
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) => fallback ?? placeholder,
      frameBuilder: (context, child, frame, sync) =>
          artworkFrame(context, child, frame, sync, placeholder),
    );
    final thumbnail = widget.online
        ? cloudThumbnail(widget.track.art, pixels)
        : null;
    final remote = thumbnail == null
        ? placeholder
        : CloudArt(thumbnail, pixels: pixels, placeholder: placeholder);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: SizedBox.square(
          dimension: widget.size,
          child: FutureBuilder(
            future: _file,
            builder: (_, result) => result.data != null
                ? from(FileImage(File.fromUri(result.data!)), fallback: remote)
                : result.connectionState == ConnectionState.done
                ? remote
                : placeholder,
          ),
        ),
      ),
    );
  }
}

class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.order,
    required this.studio,
    required this.playlist,
    this.compact = false,
    this.onlineArt = false,
  });
  final StudioTrack track;
  final int order;
  final StudioController studio;
  final List<StudioTrack> playlist;
  final bool compact, onlineArt;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context),
        active = track.id == studio.current?.id,
        liked = studio.liked(track);
    return GestureDetector(
      onSecondaryTapUp: (details) =>
          songTools(context, studio, track, details.globalPosition & Size.zero),
      onLongPressStart: (details) =>
          songTools(context, studio, track, details.globalPosition & Size.zero),
      child: Row(
        children: [
          Expanded(
            child: SpringTap(
              key: ValueKey('track-${track.id}'),
              label:
                  '${active && studio.playing ? '暂停' : '播放'} ${track.title}，${track.credit}',
              onTap: () => studio.toggle(track, playlist),
              hint: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        RecordArt(
                          track,
                          backend: studio.backend,
                          online: onlineArt,
                          size: compact ? 44 : 50,
                        ),
                        softSwap(
                          context,
                          child: !active
                              ? const SizedBox.shrink()
                              : Container(
                                  width: compact ? 44 : 50,
                                  height: compact ? 44 : 50,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: const Color(0x66000000),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: softSwap(
                                    context,
                                    child: Icon(
                                      key: ValueKey(studio.playing),
                                      studio.playing
                                          ? CupertinoIcons.waveform
                                          : CupertinoIcons.pause_fill,
                                      color: white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: motionTime(context, stateDuration),
                            curve: stateEase,
                            style: type(
                              17,
                              color: active ? colors.accent : colors.ink,
                              weight: FontWeight.w600,
                            ),
                            child: Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            track.credit,
                            style: type(13, color: colors.muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (!compact && track.duration > Duration.zero)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          clockText(track.duration),
                          style: mono(12, color: colors.muted),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          RoundTool(
            key: ValueKey('comments-${track.id}'),
            label: '歌曲评论',
            icon: CupertinoIcons.text_bubble,
            iconSize: 17,
            color: colors.muted,
            onTap: () => openSocial(
              context,
              SongCommentsPage(studio: studio, song: track),
            ),
          ),
          RoundTool(
            key: ValueKey('heart-${track.id}'),
            label: '${liked ? '取消喜欢' : '喜欢'} ${track.title}',
            icon: liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
            iconSize: 19,
            color: liked ? colors.accent : colors.muted,
            selected: liked,
            onTap: () => studio.toggleFavorite(track),
          ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: type(23, weight: FontWeight.w700)),
      ),
      ?trailing,
    ],
  );
}

class EmptyShelf extends StatelessWidget {
  const EmptyShelf({
    super.key,
    required this.icon,
    required this.text,
    this.action,
    this.onTap,
  });
  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 14),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: palette(context).muted, size: 32),
        const SizedBox(height: 12),
        Text(
          text,
          style: type(16, color: palette(context).muted),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[
          const SizedBox(height: 14),
          ActionPill(action!, onTap: onTap),
        ],
      ],
    ),
  );
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.studio,
    required this.onOpen,
    this.scene,
  });
  final StudioController studio;
  final VoidCallback onOpen;
  final WaterSceneLink? scene;
  @override
  Widget build(BuildContext context) {
    final current = studio.current!, colors = palette(context);
    return LiquidSurface(
      key: const ValueKey('mini-glass'),
      radius: 35,
      scene: scene,
      density: colors.dark ? .40 : .28,
      diffusion: 11,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 450,
                buttonSize = box.maxWidth < 345 ? 32.0 : 40.0;
            Widget tool(
              String id,
              String label,
              IconData icon,
              void Function(BuildContext, Rect) tap,
            ) => Builder(
              builder: (button) => RoundTool(
                key: ValueKey('mini-$id'),
                size: buttonSize,
                iconSize: 18,
                label: label,
                icon: icon,
                onTap: () => tap(context, anchorRect(button)),
              ),
            );
            final record = SpringTap(
              key: const ValueKey('open-player'),
              label: '展开播放器，${current.title}',
              onTap: onOpen,
              hint: false,
              child: Row(
                mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  softSwap(
                    context,
                    child: _SpinningDisc(
                      key: ValueKey(current.id),
                      studio: studio,
                      track: current,
                    ),
                  ),
                  if (wide) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: softSwap(
                        context,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          key: ValueKey(current.id),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              current.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type(15, weight: FontWeight.w700),
                            ),
                            Text(
                              current.credit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type(12, color: colors.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
            return Row(
              children: [
                wide ? Expanded(child: record) : record,
                Expanded(
                  flex: wide ? 2 : 1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TransportControls(studio: studio, compact: true),
                      PlayerProgress(
                        key: ValueKey(current.id),
                        studio: studio,
                        compact: true,
                        controlKey: 'mini-progress',
                      ),
                    ],
                  ),
                ),
                if (wide)
                  tool(
                    'fullscreen',
                    '全屏播放',
                    CupertinoIcons.fullscreen,
                    (context, _) => openFullPlayer(context, studio),
                  ),
                tool(
                  'queue',
                  '播放队列',
                  CupertinoIcons.music_note_list,
                  (context, anchor) => glassPopover<void>(
                    context,
                    anchor,
                    title: '播放队列 · ${studio.queue.length}',
                    builder: (context) => Column(
                      children: [
                        for (final track in studio.queue)
                          MenuLine(track.title, CupertinoIcons.music_note, () {
                            Navigator.pop(context);
                            studio.play(track, studio.queue);
                          }, selected: current.id == track.id),
                      ],
                    ),
                  ),
                ),
                VolumeButton(studio: studio, id: 'mini', size: buttonSize),
                tool(
                  'more',
                  '更多',
                  CupertinoIcons.ellipsis,
                  (context, anchor) => songTools(
                    context,
                    studio,
                    current,
                    anchor,
                    fullscreen: () => openFullPlayer(context, studio),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class TransportControls extends StatelessWidget {
  const TransportControls({
    super.key,
    required this.studio,
    this.compact = false,
  });
  final StudioController studio;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final size = compact ? 32.0 : 44.0, icon = compact ? 16.0 : 21.0;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RoundTool(
            label: '上一首',
            size: size,
            iconSize: icon,
            icon: CupertinoIcons.backward_end_fill,
            onTap: studio.queue.length < 2 ? null : () => studio.skip(-1),
          ),
          RoundTool(
            label: studio.playing ? '暂停播放' : '继续播放',
            size: size,
            iconSize: icon + 3,
            icon: studio.playing
                ? CupertinoIcons.pause_fill
                : CupertinoIcons.play_fill,
            onTap: () => studio.toggle(studio.current!, studio.queue),
          ),
          RoundTool(
            label: '下一首',
            size: size,
            iconSize: icon,
            icon: CupertinoIcons.forward_end_fill,
            onTap: studio.queue.length < 2 ? null : () => studio.skip(1),
          ),
        ],
      ),
    );
  }
}

class _SpinningDisc extends StatefulWidget {
  const _SpinningDisc({super.key, required this.studio, required this.track});
  final StudioController studio;
  final StudioTrack track;
  @override
  State<_SpinningDisc> createState() => _SpinningDiscState();
}

class _SpinningDiscState extends State<_SpinningDisc> {
  double angle = 0;
  late Duration last = widget.studio.timeline.value.position;
  @override
  void initState() {
    super.initState();
    widget.studio.timeline.addListener(tick);
  }

  void tick() {
    final now = widget.studio.timeline.value.position,
        elapsed = (now - last).inMilliseconds;
    last = now;
    if (widget.studio.playing &&
        elapsed > 0 &&
        elapsed <= 1500 &&
        !quiet(context)) {
      setState(() => angle += elapsed / 18000);
    }
  }

  @override
  void dispose() {
    widget.studio.timeline.removeListener(tick);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      AnimatedRotation(
        turns: quiet(context) ? 0 : angle,
        duration: motionTime(context, 200),
        curve: Curves.linear,
        child: RecordArt(
          widget.track,
          backend: widget.studio.backend,
          online: true,
          size: 44,
          radius: 22,
        ),
      ),
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette(context).paper,
          border: Border.all(width: 1.2, color: const Color(0xaaffffff)),
        ),
      ),
    ],
  );
}
