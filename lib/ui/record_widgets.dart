import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'artist_page.dart';
import 'queue_modes.dart';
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
    this.fm = false,
    this.numbered = false,
    this.removal,
    this.statistic,
  });
  final StudioTrack track;
  final int order;
  final StudioController studio;
  final List<StudioTrack> playlist;
  final bool compact, onlineArt, fm, numbered;
  final RowRemoval? removal;
  final String? statistic;
  @override
  Widget build(BuildContext context) {
    final colors = palette(context), active = track.id == studio.current?.id;
    final responsiveRow = LayoutBuilder(
      builder: (context, bounds) {
        final compactActions = bounds.maxWidth < 470;
        return Padding(
          padding: EdgeInsets.only(
            left: 8,
            right: 8,
            top: compact ? 1 : 3,
            bottom: compact ? 1 : 3,
          ),
          child: Row(
            children: [
              Expanded(
                child: SpringTap(
                  key: ValueKey('track-${track.id}'),
                  label:
                      '${active && studio.playing ? '暂停' : '播放'} ${track.title}，${track.credit}',
                  onTap: () => studio.toggle(track, playlist, fm: fm),
                  hint: false,
                  hoverTint: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        if (numbered) ...[
                          SizedBox(
                            width: 30,
                            child: Center(
                              child: softSwap(
                                context,
                                child: _TrackScope.hot(context)
                                    ? Icon(
                                        active && studio.playing
                                            ? CupertinoIcons.pause_fill
                                            : CupertinoIcons.play_fill,
                                        key: const ValueKey('number-play'),
                                        size: 15,
                                        color: colors.accent,
                                      )
                                    : Text(
                                        '${order + 1}',
                                        key: ValueKey('number-${track.id}'),
                                        style: mono(
                                          13,
                                          color: active
                                              ? colors.accent
                                              : colors.muted,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        AnimatedScale(
                          scale: active ? 1.055 : 1,
                          duration: motionTime(context, 280),
                          curve: cleanEase,
                          child: Stack(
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
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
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
                              ArtistByline(track, studio),
                              if (statistic != null)
                                Text(
                                  statistic!,
                                  maxLines: 1,
                                  style: mono(11, color: colors.muted),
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
                iconSize: compactActions ? 16 : 18,
                size: compactActions ? 34 : 42,
                color: colors.muted,
                onTap: () => openSocial(
                  context,
                  SongCommentsPage(studio: studio, song: track),
                ),
              ),
              const SizedBox(width: 2),
              ListenableBuilder(
                listenable: studio,
                builder: (context, _) {
                  final currentLike = studio.liked(track);
                  return RoundTool(
                    key: ValueKey('heart-${track.id}'),
                    label: '${currentLike ? '取消喜欢' : '喜欢'} ${track.title}',
                    icon: currentLike
                        ? CupertinoIcons.heart_fill
                        : CupertinoIcons.heart,
                    iconSize: compactActions ? 18 : 21,
                    size: compactActions ? 34 : 42,
                    color: currentLike ? colors.accent : colors.muted,
                    selected: currentLike,
                    onTap: () => studio.toggleFavorite(track),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
    return GestureDetector(
      onSecondaryTapUp: (details) {
        final anchor = details.globalPosition & const Size(1, 1);
        songTools(context, studio, track, anchor, removal: removal);
      },
      onLongPressStart: (details) {
        final anchor = details.globalPosition & const Size(1, 1);
        songTools(context, studio, track, anchor, removal: removal);
      },
      child: _TrackHover(active: active, child: responsiveRow),
    );
  }
}

class _TrackHover extends StatefulWidget {
  const _TrackHover({required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  State<_TrackHover> createState() => _TrackHoverState();
}

class _TrackHoverState extends State<_TrackHover> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: AnimatedContainer(
      duration: motionTime(context, 230),
      curve: cleanEase,
      decoration: BoxDecoration(
        color: palette(context).accent.withValues(
          alpha: hovered
              ? .075
              : widget.active
              ? .035
              : 0,
        ),
        borderRadius: BorderRadius.circular(21),
      ),
      child: _TrackScope(hovered: hovered, child: widget.child),
    ),
  );
}

class _TrackScope extends InheritedWidget {
  const _TrackScope({required this.hovered, required super.child});
  final bool hovered;
  static bool hot(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TrackScope>()?.hovered ??
      false;
  @override
  bool updateShouldNotify(_TrackScope oldWidget) =>
      hovered != oldWidget.hovered;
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
                              studio.trial
                                  ? '试听 · ${current.title}'
                                  : current.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: type(15, weight: FontWeight.w700),
                            ),
                            ArtistByline(current, studio, size: 12),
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
                      Transform.translate(
                        offset: const Offset(0, 4),
                        child: TransportControls(studio: studio, compact: true),
                      ),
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
                        Align(
                          alignment: Alignment.centerRight,
                          child: QueueModeButton(studio),
                        ),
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
                    playbackOptions: true,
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
    this.fullscreen = false,
  });
  final StudioController studio;
  final bool compact, fullscreen;
  @override
  Widget build(BuildContext context) {
    final size = fullscreen
            ? 48.0
            : compact
            ? 32.0
            : 44.0,
        icon = fullscreen
            ? 24.0
            : compact
            ? 16.0
            : 21.0;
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
          if (fullscreen) const SizedBox(width: 8),
          RoundTool(
            label: studio.playing ? '暂停播放' : '继续播放',
            size: size,
            iconSize: icon + 3,
            fill: fullscreen ? palette(context).accentWash : null,
            color: fullscreen ? palette(context).lyricInk : null,
            icon: studio.playing
                ? CupertinoIcons.pause_fill
                : CupertinoIcons.play_fill,
            onTap: () => studio.toggle(studio.current!, studio.queue),
          ),
          if (fullscreen) const SizedBox(width: 8),
          RoundTool(
            label: '下一首',
            size: size,
            iconSize: icon,
            icon: CupertinoIcons.forward_end_fill,
            onTap: studio.queue.length < 2 && !studio.privateFm
                ? null
                : () => studio.skip(1),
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
