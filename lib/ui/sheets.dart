import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import '../studio/lyrics.dart';
import 'lyric_view.dart';
import 'design.dart';
import 'cloud_pages.dart';
import 'feature_layout.dart';
import 'frosted.dart';
import 'record_widgets.dart';
import 'song_comments.dart';
import 'social_widgets.dart';

Future<void> openPlayer(BuildContext context, StudioController studio) =>
    Navigator.push(
      context,
      RawDialogRoute<void>(
        barrierLabel: '关闭面板',
        barrierColor: const Color(0x590c0b12),
        transitionDuration: motionTime(context, 250),
        transitionBuilder: (_, animation, secondary, child) => SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: cleanEase)),
          child: child,
        ),
        pageBuilder: (context, animation, secondary) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              8,
              4,
              8,
              MediaQuery.viewInsetsOf(context).bottom + 8,
            ),
            child: LayoutBuilder(
              builder: (context, bounds) => Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 542),
                  child: SizedBox(
                    width: double.infinity,
                    height: math.min(
                      bounds.maxHeight,
                      math.min(690, MediaQuery.sizeOf(context).height * .87),
                    ),
                    child: PlayerSheet(studio: studio),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

class _SheetHeader extends StatelessWidget {
  const _SheetHeader(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(height: 8),
      Container(
        height: 4,
        width: 34,
        decoration: BoxDecoration(
          color: palette(context).line,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 3, 9, 3),
        child: Row(
          children: [
            Expanded(
              child: Text(title, style: type(21, weight: FontWeight.w700)),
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
  const PlayerSheet({super.key, required this.studio});
  final StudioController studio;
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
          final content = Column(
            children: [
              const _SheetHeader('正在播放'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ModeSelector(
                  const ['唱片', '歌词', '队列'],
                  _mode,
                  (value) => setState(() => _mode = value),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 7),
                  child: softSwap(
                    context,
                    child: KeyedSubtree(
                      key: ValueKey(
                        '$_mode-${_mode == 2 ? 'queue' : track.id}',
                      ),
                      child: switch (_mode) {
                        1 => _Lyrics(studio: studio, track: track),
                        2 => ListView.builder(
                          itemCount: studio.queue.length,
                          itemBuilder: (context, index) => TrackRow(
                            track: studio.queue[index],
                            order: index,
                            studio: studio,
                            playlist: studio.queue,
                            onlineArt: true,
                          ),
                        ),
                        _ => LayoutBuilder(
                          builder: (context, space) => Center(
                            child: RecordArt(
                              track,
                              backend: studio.backend,
                              online: true,
                              size: math.min(
                                space.maxHeight,
                                math.min(320.0, space.maxWidth),
                              ),
                              radius: 36,
                            ),
                          ),
                        ),
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 16, 0),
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
                            Text(
                              track.credit,
                              style: type(13, color: palette(context).muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
              ),
              _Progress(key: ValueKey(track.id), studio: studio),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RoundTool(
                    label: '上一首',
                    icon: CupertinoIcons.backward_end_fill,
                    iconSize: 28,
                    onTap: studio.queue.length < 2
                        ? null
                        : () => studio.skip(-1),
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
                    onTap: studio.queue.length < 2
                        ? null
                        : () => studio.skip(1),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.speaker_fill,
                      size: 15,
                      color: palette(context).muted,
                    ),
                    Expanded(child: _Progress(studio: studio, volume: true)),
                    Icon(
                      CupertinoIcons.speaker_3_fill,
                      size: 17,
                      color: palette(context).muted,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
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
          final radius = BorderRadius.circular(40);
          return ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!palette(context).high)
                  IgnorePointer(
                    child: Opacity(
                      opacity: .72,
                      child: ImageFiltered(
                        imageFilter: ui.ImageFilter.blur(
                          sigmaX: 30,
                          sigmaY: 30,
                          tileMode: TileMode.clamp,
                        ),
                        child: softSwap(
                          context,
                          expand: true,
                          child: FittedBox(
                            key: ValueKey(track.id),
                            fit: BoxFit.cover,
                            child: RecordArt(
                              track,
                              backend: studio.backend,
                              online: true,
                              size: 200,
                              radius: 0,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                FrostedSurface(
                  key: const ValueKey('player-frost'),
                  strength: palette(context).dark ? .64 : .65,
                  radius: radius,
                  child: foreground,
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _Progress extends StatefulWidget {
  const _Progress({super.key, required this.studio, this.volume = false});
  final StudioController studio;
  final bool volume;
  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress> {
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
          horizontal: widget.volume ? 0 : 24,
          vertical: 2,
        ),
        child: Column(
          children: [
            SizedBox(
              height: 44,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, bounds) {
                  double at(double pixel) =>
                      ((pixel - 22) / math.max(1, bounds.maxWidth - 44)).clamp(
                        0.0,
                        1.0,
                      ) *
                      max;
                  final enabled = widget.volume || value.total > Duration.zero;
                  return GestureDetector(
                    key: ValueKey(
                      widget.volume ? 'volume-track' : 'playback-track',
                    ),
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: enabled
                        ? (details) => _seek(at(details.localPosition.dx))
                        : null,
                    onHorizontalDragStart: enabled
                        ? (details) {
                            ++_commit;
                            setState(
                              () => _drag = at(details.localPosition.dx),
                            );
                          }
                        : null,
                    onHorizontalDragUpdate: enabled
                        ? (details) {
                            final next = at(details.localPosition.dx);
                            setState(() => _drag = next);
                            if (widget.volume) {
                              widget.studio.setVolume(next / 100);
                            }
                          }
                        : null,
                    onHorizontalDragCancel: () => setState(() => _drag = null),
                    onHorizontalDragEnd: enabled
                        ? (_) => _seek(_drag ?? position)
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
                        duration: motionTime(context, _drag == null ? 140 : 85),
                        curve: cleanEase,
                        builder: (context, displayed, _) => Focus(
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
                            builder: (context) => Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                              ),
                              child: CustomPaint(
                                painter: _SeekPaint(
                                  (displayed / max).clamp(0, 1),
                                  palette(context),
                                  Focus.of(context).hasFocus,
                                ),
                                size: const Size(double.infinity, 44),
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
            if (!widget.volume)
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

class _SeekPaint extends CustomPainter {
  const _SeekPaint(this.fraction, this.colors, this.focused);
  final double fraction;
  final StudioPalette colors;
  final bool focused;
  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2, end = size.width * fraction;
    final paint = Paint()
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = colors.ink.withValues(alpha: .16);
    canvas.drawLine(Offset(0, middle), Offset(size.width, middle), paint);
    canvas.drawLine(
      Offset(0, middle),
      Offset(end, middle),
      paint..color = colors.accent,
    );
    final center = Offset(end, middle);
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
  }

  @override
  bool shouldRepaint(_SeekPaint oldDelegate) =>
      fraction != oldDelegate.fraction ||
      colors.dark != oldDelegate.colors.dark ||
      colors.high != oldDelegate.colors.high ||
      colors.accent != oldDelegate.colors.accent ||
      focused != oldDelegate.focused;
}

class _Lyrics extends StatefulWidget {
  const _Lyrics({required this.studio, required this.track});
  final StudioController studio;
  final StudioTrack track;
  @override
  State<_Lyrics> createState() => _LyricsState();
}

class _LyricsState extends State<_Lyrics> {
  late Future<String> _text = widget.studio.backend.lyrics(widget.track);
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
                final retry = widget.studio.backend.lyrics(widget.track);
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
