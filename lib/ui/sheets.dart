import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'cloud_pages.dart';
import 'feature_layout.dart';
import 'pages.dart';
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
  int _source = 0;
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
    if (term.isEmpty || _source == 0) return;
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
      final local = _source == 0;
      final records = local ? widget.studio.localResults(_text.text) : _results;
      final state = _busy
          ? 'loading'
          : _error != null
          ? 'error'
          : !_searched && (!local || _text.text.trim().isEmpty)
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
                      ModeSelector(
                        const ['本机', '网易云'],
                        _source,
                        (value) => setState(() {
                          _source = value;
                          _reset();
                        }),
                      ),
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
                  placeholder: local ? '歌曲、艺人或专辑' : '搜索网易云歌曲',
                  padding: const EdgeInsets.all(13),
                  decoration: fieldDecoration(context),
                  prefix: const Padding(
                    padding: EdgeInsets.only(left: 14),
                    child: Icon(CupertinoIcons.search, size: 18),
                  ),
                  suffix: reveal(
                    context,
                    local
                        ? null
                        : RoundTool(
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
                                child: FavoritesPage(studio: widget.studio),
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
                          onlineArt: !local,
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
      final online = track.origin == TrackOrigin.cloud;
      final liked = studio.liked(track, online: online);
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
                            onlineArt:
                                studio.queue[index].origin == TrackOrigin.cloud,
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
                      track.origin != TrackOrigin.cloud
                          ? null
                          : RoundTool(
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
                      onTap: () => studio.toggleFavorite(track, online: online),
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
              const SizedBox(height: 14),
            ],
          );
          final needed = MediaQuery.textScalerOf(context).scale(1) > 1.5
              ? 480.0
              : 380.0;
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
  const _Progress({super.key, required this.studio});
  final StudioController studio;
  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState extends State<_Progress> {
  double? _drag;
  Future<void> _seek(double position) async {
    await widget.studio.seek(Duration(milliseconds: position.round()));
    if (mounted) setState(() => _drag = null);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.studio.timeline,
    builder: (context, value, child) {
      final max = math.max(1, value.total.inMilliseconds).toDouble();
      final position = (_drag ?? value.position.inMilliseconds.toDouble())
          .clamp(0.0, max);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 3),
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
                  final enabled = value.total > Duration.zero;
                  return GestureDetector(
                    key: const ValueKey('playback-track'),
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: enabled
                        ? (details) => _seek(at(details.localPosition.dx))
                        : null,
                    onHorizontalDragStart: enabled
                        ? (details) => setState(
                            () => _drag = at(details.localPosition.dx),
                          )
                        : null,
                    onHorizontalDragUpdate: enabled
                        ? (details) => setState(
                            () => _drag = at(details.localPosition.dx),
                          )
                        : null,
                    onHorizontalDragCancel: () => setState(() => _drag = null),
                    onHorizontalDragEnd: enabled
                        ? (_) => _seek(_drag ?? position)
                        : null,
                    child: Semantics(
                      label: '播放进度',
                      slider: true,
                      increasedValue: enabled
                          ? clockText(
                              Duration(
                                milliseconds: (position + 5000)
                                    .clamp(0, max)
                                    .round(),
                              ),
                            )
                          : null,
                      decreasedValue: enabled
                          ? clockText(
                              Duration(
                                milliseconds: (position - 5000)
                                    .clamp(0, max)
                                    .round(),
                              ),
                            )
                          : null,
                      onIncrease: enabled
                          ? () => _seek((position + 5000).clamp(0, max))
                          : null,
                      onDecrease: enabled
                          ? () => _seek((position - 5000).clamp(0, max))
                          : null,
                      value: clockText(
                        Duration(milliseconds: position.round()),
                      ),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: position),
                        duration: _drag == null
                            ? motionTime(context, 140)
                            : Duration.zero,
                        builder: (context, displayed, _) => Focus(
                          onKeyEvent: (_, event) {
                            if (!enabled || event is KeyUpEvent) {
                              return KeyEventResult.ignored;
                            }
                            final delta =
                                event.logicalKey ==
                                    LogicalKeyboardKey.arrowRight
                                ? 5000
                                : event.logicalKey ==
                                      LogicalKeyboardKey.arrowLeft
                                ? -5000
                                : 0;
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
    canvas.drawCircle(
      center.translate(0, 1),
      7.5,
      paint..color = const Color(0x440a1320),
    );
    canvas.drawCircle(
      center,
      7,
      paint..color = colors.high ? colors.ink : white,
    );
  }

  @override
  bool shouldRepaint(_SeekPaint oldDelegate) =>
      fraction != oldDelegate.fraction ||
      colors.dark != oldDelegate.colors.dark ||
      colors.high != oldDelegate.colors.high ||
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
      final lines = (result.data ?? '')
          .replaceAll(RegExp(r'\[\d{1,3}:\d\d(?:[.:]\d+)?\]'), '')
          .split('\n')
          .map((row) => row.trim())
          .where(
            (row) =>
                row.isNotEmpty &&
                !row.startsWith(
                  RegExp(r'^\[(?:ar|al|ti|by|offset):', caseSensitive: false),
                ),
          )
          .join('\n\n');
      if (lines.isEmpty) {
        return softSwap(
          context,
          child: Center(
            key: const ValueKey('lyrics-empty'),
            child: Text(
              widget.track.origin == TrackOrigin.session ? '纯音乐' : '暂无歌词',
              style: type(17, color: palette(context).muted),
            ),
          ),
        );
      }
      return softSwap(
        context,
        child: ListView(
          key: const ValueKey('lyrics-lines'),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          children: [CopyText(lines, style: type(18, height: 1.45))],
        ),
      );
    },
  );
}
