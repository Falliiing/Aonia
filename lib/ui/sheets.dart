import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import '../studio/lyrics.dart';
import 'lyric_view.dart';
import 'design.dart';
import 'cloud_pages.dart';
import 'feature_layout.dart';
import 'glass_popover.dart';
import 'liquid_surface.dart';
import 'water_scene.dart';
import 'full_player.dart';
import 'artist_page.dart';
import 'floating_player.dart';
import 'player_presence.dart';
import 'queue_modes.dart';
import 'record_widgets.dart';
import 'song_comments.dart';
import 'social_widgets.dart';

Future<void> openPlayer(
  BuildContext context,
  StudioController studio, {
  WaterSceneLink? scene,
}) {
  final source = scene ?? SceneScope.maybeOf(context);
  return Navigator.push(
    context,
    RawDialogRoute<void>(
      barrierLabel: '关闭面板',
      barrierColor: const Color(0x230f1420),
      transitionDuration: motionTime(context, 250),
      transitionBuilder: (_, animation, secondary, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(
            begin: .96,
            end: 1.0,
          ).animate(animation.drive(CurveTween(curve: cleanEase))),
          child: child,
        ),
      ),
      pageBuilder: (context, animation, secondary) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            10,
            10,
            10,
            MediaQuery.viewInsetsOf(context).bottom + 10,
          ),
          child: _PlayerCanvas(studio: studio, scene: source),
        ),
      ),
    ),
  );
}

class _PlayerCanvas extends StatefulWidget {
  const _PlayerCanvas({required this.studio, this.scene});
  final StudioController studio;
  final WaterSceneLink? scene;
  @override
  State<_PlayerCanvas> createState() => _PlayerCanvasState();
}

class _PlayerCanvasState extends State<_PlayerCanvas> {
  Rect? custom, start;
  Offset origin = Offset.zero;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final size = bounds.biggest;
      final desktop = const {
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);
      final movable = desktop && size.width >= 440 && size.height >= 320;
      final minW = math.min(388.0, size.width),
          minH = math.min(354.0, size.height);
      Rect fit(Rect rect) {
        final width = rect.width.clamp(minW, size.width),
            height = rect.height.clamp(minH, size.height);
        return Rect.fromLTWH(
          rect.left.clamp(0, size.width - width),
          rect.top.clamp(0, size.height - height),
          width,
          height,
        );
      }

      final initial = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: movable
            ? (size.width * .79).clamp(
                minW,
                math.max(minW, math.min(size.width, 960.0)),
              )
            : math.min(size.width, 542.0),
        height: math.min(
          movable ? 648.0 : 690.0,
          size.height * (movable ? .82 : .91),
        ),
      );
      final rect = fit(movable ? custom ?? initial : initial);
      void begin(DragStartDetails details) {
        start = rect;
        origin = details.globalPosition;
      }

      void update(DragUpdateDetails details, bool resize) {
        final base = start;
        if (base == null) return;
        final delta = details.globalPosition - origin;
        setState(
          () => custom = resize
              ? Rect.fromLTRB(
                  (base.left + delta.dx).clamp(0, base.right - minW),
                  base.top,
                  base.right,
                  (base.bottom + delta.dy).clamp(base.top + minH, size.height),
                )
              : fit(base.shift(delta)),
        );
      }

      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fromRect(
            rect: rect,
            child: PlayerPresence(
              enabled: desktop,
              builder: (context, idle) => PlayerSheet(
                studio: widget.studio,
                scene: widget.scene,
                idle: idle,
                canFloat:
                    desktop && defaultTargetPlatform == TargetPlatform.windows,
                handle: movable
                    ? PlayerGrip(
                        key: const ValueKey('player-drag'),
                        resize: false,
                        onStart: begin,
                        onUpdate: (details) => update(details, false),
                        onEnd: () => start = null,
                      )
                    : null,
                resize: movable
                    ? PlayerGrip(
                        key: const ValueKey('player-resize'),
                        resize: true,
                        onStart: begin,
                        onUpdate: (details) => update(details, true),
                        onEnd: () => start = null,
                      )
                    : null,
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader(this.title, this.studio, this.handle, this.canFloat);
  final String title;
  final StudioController studio;
  final Widget? handle;
  final bool canFloat;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      handle ?? const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 3, 9, 3),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: type(21, weight: FontWeight.w700)),
            ),
            if (canFloat)
              RoundTool(
                key: const ValueKey('detach-player'),
                label: '桌面悬浮窗',
                icon: CupertinoIcons.rectangle_on_rectangle,
                onTap: () async {
                  final route = ModalRoute.of(context);
                  if (await FloatingBridge.open(context, studio) &&
                      context.mounted &&
                      route?.isCurrent == true) {
                    Navigator.pop(context);
                  }
                },
              ),
            RoundTool(
              label: '全屏播放',
              icon: CupertinoIcons.fullscreen,
              onTap: () => openFullPlayer(context, studio),
            ),
            RoundTool(
              key: const ValueKey('close-sheet'),
              label: '关闭',
              icon: CupertinoIcons.xmark,
              fill: palette(context).fill,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ],
  );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.studio});
  final StudioController studio;
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _text = TextEditingController();
  bool _busy = false, _searched = false;
  int _request = 0;
  List<StudioTrack> _results = [];
  String? _error;
  void _reset() {
    _request++;
    _busy = false;
    _searched = false;
    _error = null;
    _results = [];
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final term = _text.text.trim();
    if (term.isEmpty) return;
    final serial = ++_request;
    setState(() {
      _busy = true;
      _error = null;
      _searched = true;
    });
    try {
      final hits = await widget.studio.backend.searchCloud(term);
      if (mounted && serial == _request) setState(() => _results = hits);
    } catch (error) {
      if (mounted && serial == _request) {
        setState(
          () => _error = error is StudioError ? error.message : '搜索失败，请重试',
        );
      }
    } finally {
      if (mounted && serial == _request) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.studio,
    builder: (context, child) {
      final records = _results;
      final state = _busy
          ? 'loading'
          : _error != null
          ? 'error'
          : !_searched
          ? 'idle'
          : records.isEmpty
          ? 'empty'
          : 'list';
      final side = pageInset(MediaQuery.sizeOf(context).width);
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(side, 13, side, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      Text('搜索', style: type(30, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: side),
                child: GlassInput(
                  key: const ValueKey('search-input'),
                  controller: _text,
                  onChanged: (_) => setState(_reset),
                  onSubmitted: (_) => _submit(),
                  textInputAction: TextInputAction.search,
                  placeholder: '搜索网易云歌曲',
                  padding: const EdgeInsets.all(13),
                  decoration: fieldDecoration(context),
                  prefix: const Padding(
                    padding: EdgeInsets.only(left: 14),
                    child: Icon(CupertinoIcons.search, size: 18),
                  ),
                  suffix: reveal(
                    context,
                    RoundTool(
                      label: '提交搜索',
                      icon: CupertinoIcons.arrow_right,
                      onTap: _text.text.trim().isEmpty ? null : _submit,
                    ),
                    axis: Axis.horizontal,
                  ),
                ),
              ),
              Expanded(
                child: softSwap(
                  context,
                  expand: true,
                  child: KeyedSubtree(
                    key: ValueKey(state),
                    child: switch (state) {
                      'loading' => const Center(child: GlassActivity()),
                      'error' => Center(
                        child: EmptyShelf(
                          icon: CupertinoIcons.wifi_slash,
                          text: _error!,
                          action: '重试',
                          onTap: _submit,
                        ),
                      ),
                      'idle' => ListView(
                        padding: EdgeInsets.fromLTRB(
                          side,
                          21,
                          side,
                          dockClearance(widget.studio.current != null),
                        ),
                        children: [
                          StudioRow(
                            key: const ValueKey('open-charts'),
                            title: '排行榜',
                            leading: Icon(
                              CupertinoIcons.chart_bar,
                              color: palette(context).accent,
                            ),
                            onTap: () => openSocial(
                              context,
                              FeatureFrame(
                                name: '排行榜',
                                child: CloudChartsPage(studio: widget.studio),
                              ),
                            ),
                          ),
                          StudioRow(
                            key: const ValueKey('open-favorites'),
                            title: '喜欢的音乐',
                            leading: Icon(
                              CupertinoIcons.heart,
                              color: palette(context).accent,
                            ),
                            onTap: () => openSocial(
                              context,
                              FeatureFrame(
                                name: '喜欢的音乐',
                                child: CloudLikesPage(studio: widget.studio),
                              ),
                            ),
                          ),
                        ],
                      ),
                      'empty' => const Center(
                        child: EmptyShelf(
                          icon: CupertinoIcons.search,
                          text: '没有找到歌曲',
                        ),
                      ),
                      _ => ListView.builder(
                        padding: EdgeInsets.fromLTRB(
                          side,
                          9,
                          side,
                          dockClearance(widget.studio.current != null),
                        ),
                        itemCount: records.length,
                        itemBuilder: (context, index) => TrackRow(
                          track: records[index],
                          onlineArt: true,
                          order: index,
                          studio: widget.studio,
                          playlist: records,
                        ),
                      ),
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class PlayerSheet extends StatefulWidget {
  const PlayerSheet({
    super.key,
    required this.studio,
    this.scene,
    this.handle,
    this.resize,
    this.idle = false,
    this.canFloat = false,
  });
  final StudioController studio;
  final WaterSceneLink? scene;
  final Widget? handle, resize;
  final bool idle, canFloat;
  @override
  State<PlayerSheet> createState() => _PlayerSheetState();
}

class _PlayerSheetState extends State<PlayerSheet> {
  int _mode = 0;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.studio,
    builder: (context, child) {
      final studio = widget.studio, track = studio.current;
      if (track == null) return const SizedBox.shrink();
      final liked = studio.liked(track);
      return LayoutBuilder(
        builder: (context, box) {
          final wide =
              box.maxWidth >= 680 &&
              box.maxHeight >= 442 &&
              MediaQuery.textScalerOf(context).scale(1) <= 1.55;
          final mode = wide && _mode == 0 ? 1 : _mode;
          Widget cover(double size) => RecordArt(
            track,
            backend: studio.backend,
            online: true,
            size: size,
            radius: 26,
          );
          final selector = ModeSelector(
            wide ? const ['歌词', '队列'] : const ['唱片', '歌词', '队列'],
            wide ? mode - 1 : mode,
            (value) => setState(() => _mode = wide ? value + 1 : value),
          );
          final pane = softSwap(
            context,
            expand: true,
            child: KeyedSubtree(
              key: ValueKey('$mode-${mode == 2 ? 'queue' : track.id}'),
              child: switch (mode) {
                1 => TrackLyrics(studio: studio, track: track),
                2 => Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: QueueModeButton(studio),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: studio.queue.length,
                        itemBuilder: (context, index) => TrackRow(
                          track: studio.queue[index],
                          order: index,
                          studio: studio,
                          playlist: studio.queue,
                          onlineArt: true,
                        ),
                      ),
                    ),
                  ],
                ),
                _ => LayoutBuilder(
                  builder: (context, space) => Center(
                    child: cover(
                      math.min(space.maxHeight, math.min(320, space.maxWidth)),
                    ),
                  ),
                ),
              },
            ),
          );
          final metadata = Padding(
            padding: wide
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(24, 4, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: softSwap(
                    context,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      key: ValueKey(track.id),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          style: type(22, weight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        ArtistByline(track, studio),
                      ],
                    ),
                  ),
                ),
                reveal(
                  context,
                  RoundTool(
                    key: const ValueKey('player-comments'),
                    label: '歌曲评论',
                    icon: CupertinoIcons.text_bubble,
                    color: palette(context).accent,
                    onTap: () => openSocial(
                      context,
                      SongCommentsPage(studio: studio, song: track),
                    ),
                  ),
                  axis: Axis.horizontal,
                ),
                VolumeButton(studio: studio, id: 'sheet'),
                RoundTool(
                  label: liked ? '取消喜欢' : '喜欢这首歌',
                  icon: liked
                      ? CupertinoIcons.heart_fill
                      : CupertinoIcons.heart,
                  onTap: () => studio.toggleFavorite(track),
                  color: palette(context).accent,
                ),
              ],
            ),
          );
          final progress = PlayerProgress(
            key: ValueKey(track.id),
            studio: studio,
          );
          final transport = Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoundTool(
                label: '上一首',
                icon: CupertinoIcons.backward_end_fill,
                iconSize: 28,
                onTap: studio.queue.length < 2 ? null : () => studio.skip(-1),
              ),
              const SizedBox(width: 20),
              RoundTool(
                key: const ValueKey('sheet-play'),
                label: studio.playing ? '暂停播放' : '继续播放',
                icon: studio.playing
                    ? CupertinoIcons.pause_fill
                    : CupertinoIcons.play_fill,
                fill: palette(context).ink,
                color: palette(context).surface,
                size: 54,
                iconSize: 32,
                onTap: () => studio.toggle(track, studio.queue),
              ),
              const SizedBox(width: 20),
              RoundTool(
                label: '下一首',
                icon: CupertinoIcons.forward_end_fill,
                iconSize: 28,
                onTap: studio.queue.length < 2 && !studio.privateFm
                    ? null
                    : () => studio.skip(1),
              ),
            ],
          );
          final content = Column(
            children: [
              _SheetHeader('正在播放', studio, widget.handle, widget.canFloat),
              if (wide)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(30, 0, 30, 25),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 9,
                          child: LayoutBuilder(
                            builder: (context, area) {
                              final side = math.max(
                                0.0,
                                math.min(
                                  area.maxWidth,
                                  math.min(360.0, area.maxHeight - 198),
                                ),
                              );
                              return Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 370,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (side > 0)
                                        softSwap(
                                          context,
                                          child: KeyedSubtree(
                                            key: ValueKey(track.id),
                                            child: cover(side),
                                          ),
                                        ),
                                      const SizedBox(height: 16),
                                      metadata,
                                      progress,
                                      const SizedBox(height: 6),
                                      transport,
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 26),
                        Expanded(
                          flex: 11,
                          child: Column(
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: selector,
                              ),
                              const SizedBox(height: 12),
                              Expanded(child: pane),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                selector,
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 7),
                    child: pane,
                  ),
                ),
                metadata,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: progress,
                ),
                transport,
                const SizedBox(height: 16),
              ],
            ],
          );
          final needed = MediaQuery.textScalerOf(context).scale(1) > 1.5
              ? 530.0
              : 430.0;
          final foreground = box.maxHeight >= needed
              ? content
              : SingleChildScrollView(
                  child: SizedBox(height: needed, child: content),
                );
          return LiquidSurface(
            key: const ValueKey('player-glass'),
            radius: 40,
            scene: widget.scene,
            panel: true,
            density: palette(context).dark ? .68 : .62,
            diffusion: 32,
            child: softSwap(
              context,
              expand: true,
              lift: true,
              child: widget.idle
                  ? _QuietSheet(
                      key: ValueKey('quiet-${track.id}'),
                      studio: studio,
                      track: track,
                    )
                  : Stack(
                      key: const ValueKey('player-controls'),
                      fit: StackFit.expand,
                      children: [
                        foreground,
                        if (widget.resize != null)
                          Positioned(left: 8, bottom: 8, child: widget.resize!),
                      ],
                    ),
            ),
          );
        },
      );
    },
  );
}

class _QuietSheet extends StatelessWidget {
  const _QuietSheet({super.key, required this.studio, required this.track});
  final StudioController studio;
  final StudioTrack track;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 620;
      final size = math.min(
        wide ? 270.0 : 174.0,
        math.min(box.maxWidth * .34, box.maxHeight * .39),
      );
      final cover = RecordArt(
        track,
        backend: studio.backend,
        online: true,
        size: size,
        radius: 26,
      );
      final text = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Text(
            track.title,
            style: type(26, weight: FontWeight.w700),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: wide ? TextAlign.left : TextAlign.center,
          ),
          const SizedBox(height: 12),
          FutureBuilder(
            future: studio.lyricsFor(track),
            builder: (context, result) {
              final lines = parseLyrics(result.data ?? '');
              return ValueListenableBuilder(
                valueListenable: studio.timeline,
                builder: (context, value, _) {
                  final index = activeLyric(lines, value.position);
                  final line = index >= 0
                      ? lines[index].text
                      : lines.firstOrNull?.text ??
                            (result.connectionState == ConnectionState.done
                                ? '暂无歌词'
                                : '');
                  return softSwap(
                    context,
                    alignment: wide ? Alignment.centerLeft : Alignment.center,
                    child: Text(
                      line,
                      key: ValueKey(line),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textAlign: wide ? TextAlign.left : TextAlign.center,
                      style: type(
                        18,
                        color: palette(context).muted,
                        height: 1.48,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      );
      return Padding(
        padding: EdgeInsets.all(wide ? 44 : 20),
        child: Center(
          child: wide
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    cover,
                    const SizedBox(width: 34),
                    Flexible(child: text),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [cover, const SizedBox(height: 18), text],
                ),
        ),
      );
    },
  );
}

class VolumeButton extends StatelessWidget {
  const VolumeButton({
    super.key,
    required this.studio,
    required this.id,
    this.size = 40,
  });
  final StudioController studio;
  final String id;
  final double size;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: studio.volume,
    builder: (button, level, _) => RoundTool(
      key: ValueKey('$id-volume'),
      label: '音量',
      size: size,
      iconSize: 18,
      icon: level == 0
          ? CupertinoIcons.speaker_slash_fill
          : level < .5
          ? CupertinoIcons.speaker_1_fill
          : CupertinoIcons.speaker_2_fill,
      onTap: () => glassPopover<void>(
        button,
        anchorRect(button),
        title: '音量',
        width: 228,
        builder: (_) => PlayerProgress(
          studio: studio,
          volume: true,
          controlKey: '$id-volume-track',
        ),
      ),
    ),
  );
}

class PlayerProgress extends StatefulWidget {
  const PlayerProgress({
    super.key,
    required this.studio,
    this.volume = false,
    this.compact = false,
    this.controlKey,
  });
  final StudioController studio;
  final bool volume, compact;
  final String? controlKey;
  @override
  State<PlayerProgress> createState() => _ProgressState();
}

class _ProgressState extends State<PlayerProgress>
    with TickerProviderStateMixin {
  late final thumb = AnimationController.unbounded(vsync: this),
      strain = AnimationController.unbounded(vsync: this);
  bool hover = false, focus = false, scrubbing = false;
  void spring(AnimationController controller, double target, double bounce) {
    if (quiet(context)) {
      controller.value = target;
      return;
    }
    controller.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: const Duration(milliseconds: 280),
          bounce: bounce,
        ),
        controller.value,
        target,
        controller.velocity,
        snapToEnd: true,
      ),
    );
  }

  void visibility() => spring(thumb, hover || focus || scrubbing ? 1 : 0, .31);
  void contact(bool down) {
    setState(() => scrubbing = down);
    visibility();
    spring(strain, down ? .15 : 0, .22);
  }

  @override
  void dispose() {
    thumb.dispose();
    strain.dispose();
    super.dispose();
  }

  double? _drag;
  int _commit = 0;
  Future<void> _seek(double position) async {
    final serial = ++_commit;
    setState(() => _drag = position);
    if (widget.volume) {
      await widget.studio.setVolume(position / 100);
    } else {
      await widget.studio.seek(Duration(milliseconds: position.round()));
    }
    if (mounted && serial == _commit) setState(() => _drag = null);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.volume ? widget.studio.volume : widget.studio.timeline,
    builder: (context, child) {
      final value = widget.studio.timeline.value;
      final max = widget.volume
          ? 100.0
          : math.max(1, value.total.inMilliseconds).toDouble();
      final position =
          (_drag ??
                  (widget.volume
                      ? widget.studio.volume.value * 100
                      : value.position.inMilliseconds.toDouble()))
              .clamp(0.0, max);
      final step = widget.volume ? 5.0 : 5000.0;
      String label(double value) => widget.volume
          ? '${value.round()}%'
          : clockText(Duration(milliseconds: value.round()));
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.volume || widget.compact ? 0 : 24,
          vertical: 2,
        ),
        child: Column(
          children: [
            SizedBox(
              height: widget.compact ? 30 : 44,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  final inset = widget.compact ? 12.0 : 22.0;
                  double at(double pixel) =>
                      ((pixel - inset) /
                              math.max(1, bounds.maxWidth - 2 * inset))
                          .clamp(0.0, 1.0) *
                      max;
                  final enabled = widget.volume || value.total > Duration.zero;
                  return MouseRegion(
                    onEnter: (_) {
                      hover = true;
                      if (enabled) visibility();
                    },
                    onExit: (_) {
                      hover = false;
                      visibility();
                    },
                    cursor: enabled
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                    child: GestureDetector(
                      key: ValueKey(
                        widget.controlKey ??
                            (widget.volume ? 'volume-track' : 'playback-track'),
                      ),
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTapUp: enabled
                          ? (details) {
                              contact(false);
                              _seek(at(details.localPosition.dx));
                            }
                          : null,
                      onTapDown: enabled ? (_) => contact(true) : null,
                      onTapCancel: () => contact(false),
                      onHorizontalDragStart: enabled
                          ? (details) {
                              ++_commit;
                              contact(true);
                              setState(
                                () => _drag = at(details.localPosition.dx),
                              );
                            }
                          : null,
                      onHorizontalDragUpdate: enabled
                          ? (details) {
                              final next = at(details.localPosition.dx);
                              spring(
                                strain,
                                (details.delta.dx / 15).clamp(-1, 1),
                                .12,
                              );
                              setState(() => _drag = next);
                              if (widget.volume) {
                                widget.studio.setVolume(next / 100);
                              }
                            }
                          : null,
                      onHorizontalDragCancel: () {
                        contact(false);
                        setState(() => _drag = null);
                      },
                      onHorizontalDragEnd: enabled
                          ? (_) {
                              contact(false);
                              _seek(_drag ?? position);
                            }
                          : null,
                      child: Semantics(
                        label: widget.volume ? '音量' : '播放进度',
                        slider: true,
                        increasedValue: enabled
                            ? label((position + step).clamp(0, max))
                            : null,
                        decreasedValue: enabled
                            ? label((position - step).clamp(0, max))
                            : null,
                        onIncrease: enabled
                            ? () => _seek((position + step).clamp(0, max))
                            : null,
                        onDecrease: enabled
                            ? () => _seek((position - step).clamp(0, max))
                            : null,
                        value: label(position),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: position),
                          duration: motionTime(
                            context,
                            _drag == null ? 140 : 85,
                          ),
                          curve: cleanEase,
                          builder: (context, displayed, _) => Focus(
                            onFocusChange: (value) {
                              focus = value;
                              visibility();
                            },
                            onKeyEvent: (_, event) {
                              if (!enabled || event is KeyUpEvent) {
                                return KeyEventResult.ignored;
                              }
                              final delta =
                                  event.logicalKey ==
                                      LogicalKeyboardKey.arrowRight
                                  ? step
                                  : event.logicalKey ==
                                        LogicalKeyboardKey.arrowLeft
                                  ? -step
                                  : 0.0;
                              if (delta == 0) return KeyEventResult.ignored;
                              _seek((position + delta).clamp(0, max));
                              return KeyEventResult.handled;
                            },
                            child: Builder(
                              builder: (context) => Stack(
                                alignment: Alignment.center,
                                fit: StackFit.expand,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: inset,
                                    ),
                                    child: AnimatedBuilder(
                                      animation: Listenable.merge([
                                        thumb,
                                        strain,
                                      ]),
                                      builder: (context, _) => CustomPaint(
                                        painter: GlassTrackPaint(
                                          (displayed / max).clamp(0, 1),
                                          palette(context),
                                          thumb.value,
                                          strain.value,
                                          focus,
                                        ),
                                        size: const Size(double.infinity, 44),
                                      ),
                                    ),
                                  ),
                                  if (widget.compact && !widget.volume)
                                    IgnorePointer(
                                      child: AnimatedOpacity(
                                        duration: motionTime(context, 160),
                                        opacity: scrubbing ? 1 : 0,
                                        child: Align(
                                          alignment: Alignment.topCenter,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: palette(context).surface
                                                  .withValues(alpha: .94),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                  ),
                                              child: Text(
                                                '${label(position)} / ${clockText(value.total)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: mono(
                                                  10,
                                                  color: palette(context).ink,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (!widget.volume && !widget.compact)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    clockText(Duration(milliseconds: position.round())),
                    style: mono(11),
                  ),
                  Text(clockText(value.total), style: mono(11)),
                ],
              ),
          ],
        ),
      );
    },
  );
}

class GlassTrackPaint extends CustomPainter {
  const GlassTrackPaint(
    this.fraction,
    this.colors,
    this.presence,
    this.strain,
    this.focused,
  );
  final double fraction, presence, strain;
  final StudioPalette colors;
  final bool focused;
  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2, end = size.width * fraction;
    final paint = Paint()
      ..strokeWidth = 2.6 + 3.4 * presence.clamp(0, 1.25)
      ..strokeCap = StrokeCap.round
      ..color = colors.ink.withValues(alpha: .16);
    canvas.drawLine(Offset(0, middle), Offset(size.width, middle), paint);
    canvas.drawLine(
      Offset(0, middle),
      Offset(end, middle),
      paint..color = colors.accent,
    );
    final center = Offset(end, middle);
    if (presence <= .005) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    final scale = presence.clamp(.01, 1.28), amount = strain.abs().clamp(0, 1);
    canvas.scale(scale * (1 + .35 * amount), scale * (1 - .22 * amount));
    canvas.translate(-center.dx + strain * 1.8, -center.dy);
    if (focused) {
      canvas.drawCircle(
        center,
        12,
        paint..color = colors.accent.withValues(alpha: .26),
      );
    }
    final lens = Rect.fromCircle(center: center, radius: 10);
    canvas.drawShadow(Path()..addOval(lens), const Color(0x550b1526), 3, true);
    canvas.save();
    canvas.clipPath(Path()..addOval(lens));
    canvas.drawLine(
      center.translate(-11, .6),
      center.translate(1.5, .6),
      paint
        ..strokeWidth = 7.5
        ..color = colors.accent.withValues(alpha: .8),
    );
    canvas.drawOval(
      lens,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            white.withValues(alpha: .92),
            white.withValues(alpha: .26),
            colors.surface.withValues(alpha: .12),
            white.withValues(alpha: .62),
          ],
          stops: const [0, .36, .63, 1],
        ).createShader(lens),
    );
    canvas.restore();
    canvas.drawOval(
      lens,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..color = colors.high ? colors.ink : white.withValues(alpha: .89),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(GlassTrackPaint oldDelegate) =>
      fraction != oldDelegate.fraction ||
      presence != oldDelegate.presence ||
      strain != oldDelegate.strain ||
      colors.dark != oldDelegate.colors.dark ||
      colors.high != oldDelegate.colors.high ||
      colors.accent != oldDelegate.colors.accent ||
      focused != oldDelegate.focused;
}

class TrackLyrics extends StatefulWidget {
  const TrackLyrics({super.key, required this.studio, required this.track});
  final StudioController studio;
  final StudioTrack track;
  @override
  State<TrackLyrics> createState() => _LyricsState();
}

class _LyricsState extends State<TrackLyrics> {
  late Future<String> _text = widget.studio.lyricsFor(widget.track);
  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _text,
    builder: (context, result) {
      if (result.connectionState != ConnectionState.done) {
        return softSwap(
          context,
          child: const Center(
            key: ValueKey('lyrics-loading'),
            child: GlassActivity(),
          ),
        );
      }
      if (result.hasError) {
        return softSwap(
          context,
          child: Center(
            key: const ValueKey('lyrics-error'),
            child: EmptyShelf(
              icon: CupertinoIcons.text_quote,
              text: '歌词读取失败',
              action: '重试',
              onTap: () {
                final retry = widget.studio.lyricsFor(
                  widget.track,
                  retry: true,
                );
                setState(() {
                  _text = retry;
                });
              },
            ),
          ),
        );
      }
      final lines = parseLyrics(result.data ?? '');
      if (lines.isEmpty) {
        return softSwap(
          context,
          child: Center(
            key: const ValueKey('lyrics-empty'),
            child: Text('暂无歌词', style: type(17, color: palette(context).muted)),
          ),
        );
      }
      return softSwap(
        context,
        expand: true,
        child: LyricView(
          key: ValueKey(widget.track.id),
          lines: lines,
          studio: widget.studio,
        ),
      );
    },
  );
}
