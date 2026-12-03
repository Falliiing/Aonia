import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'appearance.dart';
import 'artist_page.dart';
import 'cloud_art.dart';
import 'design.dart';
import 'glass_popover.dart';
import 'lyric_view.dart';
import 'queue_modes.dart';
import 'record_widgets.dart';
import 'sheets.dart';
import 'song_tools.dart';

/// 黑胶唱片风格的全屏播放器。
///
/// 布局参照 AnniePlayer 的全屏样式：模糊封面做背景，左侧是标题与歌词，
/// 右侧是一张随播放旋转的黑胶唱片（盘面刻纹、中央贴有圆形封面），
/// 底部是进度条与播放控制。
class VinylFullPlayer extends StatelessWidget {
  const VinylFullPlayer({super.key, required this.studio});

  final StudioController studio;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.maybePop(context),
    },
    child: Focus(
      autofocus: true,
      child: ListenableBuilder(
        listenable: studio,
        builder: (context, _) {
          final track = studio.current;
          if (track == null) return const SizedBox.shrink();
          final colors = palette(context);
          final anchor =
              AppearanceScope.of(context)?.discAnchor ??
              VinylDiscAnchor.rightCenter;
          return Stack(
            fit: StackFit.expand,
            children: [
              _VinylBackdrop(track: track, backend: studio.backend),
              // 压暗/提亮背景，保证歌词与控制的可读性。
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: colors.dark
                        ? const [
                            Color(0x73000000),
                            Color(0x24000000),
                            Color(0xb8000000),
                          ]
                        : const [
                            Color(0x59ffffff),
                            Color(0x14ffffff),
                            Color(0xa8ffffff),
                          ],
                  ),
                ),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final wide = box.maxWidth >= 720;
                    final low = wide && box.maxHeight < 460;
                    return Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(24, low ? 4 : 10, 14, 0),
                          child: _VinylHeader(studio: studio),
                        ),
                        Expanded(
                          child: wide
                              ? _VinylWideLayout(
                                  studio: studio,
                                  track: track,
                                  low: low,
                                  anchor: anchor,
                                )
                              : _VinylPortraitLayout(
                                  studio: studio,
                                  track: track,
                                ),
                        ),
                        _VinylTransport(studio: studio, track: track),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _VinylHeader extends StatelessWidget {
  const _VinylHeader({required this.studio});

  final StudioController studio;

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    return Row(
      children: [
        Icon(CupertinoIcons.waveform, color: colors.accent, size: 18),
        const SizedBox(width: 8),
        Text('正在播放', style: type(15, color: colors.muted)),
        if (studio.trial) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '试听',
              style: type(11, color: colors.accent, weight: FontWeight.w600),
            ),
          ),
        ],
        const Spacer(),
        RoundTool(
          key: const ValueKey('exit-fullscreen'),
          label: '退出全屏',
          icon: CupertinoIcons.fullscreen_exit,
          iconSize: 24,
          size: 44,
          color: colors.ink,
          onTap: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

class _VinylWideLayout extends StatelessWidget {
  const _VinylWideLayout({
    required this.studio,
    required this.track,
    required this.low,
    required this.anchor,
  });

  final StudioController studio;
  final StudioTrack track;
  final bool low;
  final VinylDiscAnchor anchor;

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final titleShadow = colors.dark
        ? const [Shadow(color: Color(0x66000000), blurRadius: 10)]
        : null;
    return LayoutBuilder(
      builder: (context, box) {
        final base = math.min(
          box.maxHeight - (low ? 16 : 40),
          math.min(box.maxWidth * .46, 480.0),
        );
        final topRight = anchor == VinylDiscAnchor.topRight;
        // 以旧版可用尺寸为基准，整体放大 1.35 倍；右上样式再额外放大。
        final discSize = (base * 1.35 * (topRight ? 1.25 : 1.0)).clamp(
          0.0,
          900.0,
        );
        // 右上角样式让唱片溢出边缘，由 Stack 裁切出"探出画面"的效果。
        final discRight = topRight ? -discSize * .14 : 28.0;
        final reserve =
            math.min(discSize + discRight, box.maxWidth * .62) + 20.0;
        return Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                low ? 26 : 52,
                low ? 10 : 20,
                reserve,
                6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studio.trial ? '试听 · ${track.title}' : track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type(
                      low ? 21 : 30,
                      color: colors.ink,
                      weight: FontWeight.w700,
                    ).copyWith(shadows: titleShadow),
                  ),
                  const SizedBox(height: 8),
                  ArtistByline(track, studio, size: low ? 13 : 16),
                  SizedBox(height: low ? 12 : 28),
                  Expanded(
                    child: TrackLyrics(
                      key: ValueKey(track.id),
                      studio: studio,
                      track: track,
                      density: low
                          ? LyricDensity.landscape
                          : LyricDensity.spacious,
                      centered: low,
                    ),
                  ),
                ],
              ),
            ),
            if (discSize >= 60)
              Positioned(
                right: discRight,
                top: topRight ? -discSize * .14 : 0,
                bottom: 0,
                child: Align(
                  alignment: topRight
                      ? Alignment.topRight
                      : Alignment.centerRight,
                  child: VinylDisc(
                    key: ValueKey('disc-${track.id}'),
                    studio: studio,
                    track: track,
                    size: discSize,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _VinylPortraitLayout extends StatelessWidget {
  const _VinylPortraitLayout({required this.studio, required this.track});

  final StudioController studio;
  final StudioTrack track;

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final titleShadow = colors.dark
        ? const [Shadow(color: Color(0x66000000), blurRadius: 10)]
        : null;
    return LayoutBuilder(
      builder: (context, box) {
        final showDisc = box.maxHeight >= 640;
        final discSize = math.min(
          box.maxWidth * .62,
          math.min(box.maxHeight * .32, 300.0),
        );
        return Column(
          children: [
            if (showDisc && discSize > 80) ...[
              const SizedBox(height: 8),
              VinylDisc(
                key: ValueKey('disc-${track.id}'),
                studio: studio,
                track: track,
                size: discSize,
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      studio.trial ? '试听 · ${track.title}' : track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: type(
                        21,
                        color: colors.ink,
                        weight: FontWeight.w700,
                      ).copyWith(shadows: titleShadow),
                    ),
                    const SizedBox(height: 4),
                    ArtistByline(track, studio, size: 14),
                  ],
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
                child: Row(
                  children: [
                    RecordArt(
                      track,
                      backend: studio.backend,
                      online: true,
                      size: 56,
                      radius: 14,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            studio.trial ? '试听 · ${track.title}' : track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: type(
                              20,
                              color: colors.ink,
                              weight: FontWeight.w700,
                            ).copyWith(shadows: titleShadow),
                          ),
                          ArtistByline(track, studio, size: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: TrackLyrics(
                key: ValueKey(track.id),
                studio: studio,
                track: track,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _VinylTransport extends StatelessWidget {
  const _VinylTransport({required this.studio, required this.track});

  final StudioController studio;
  final StudioTrack track;

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    Widget sideTool(
      String id,
      String label,
      IconData icon,
      void Function(BuildContext, Rect) tap,
    ) => Builder(
      builder: (button) => RoundTool(
        key: ValueKey('vinyl-$id'),
        label: label,
        size: 42,
        iconSize: 20,
        color: colors.ink,
        icon: icon,
        onTap: () => tap(context, anchorRect(button)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 2, 18, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _PositionClock(studio: studio),
              const SizedBox(width: 12),
              Expanded(
                child: PlayerProgress(
                  key: ValueKey(track.id),
                  studio: studio,
                  controlKey: 'vinyl-progress',
                ),
              ),
              const SizedBox(width: 12),
              _DurationClock(studio: studio),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              VolumeButton(
                key: const ValueKey('vinyl-volume'),
                studio: studio,
                id: 'vinyl',
                size: 42,
              ),
              const Spacer(),
              Transform.translate(
                offset: const Offset(0, -4),
                child: TransportControls(studio: studio, fullscreen: true),
              ),
              const Spacer(),
              sideTool(
                'queue',
                '播放队列',
                CupertinoIcons.music_note_list,
                (context, anchor) => openQueuePopover(context, anchor, studio),
              ),
              sideTool(
                'more',
                '更多',
                CupertinoIcons.ellipsis,
                (context, anchor) => songTools(
                  context,
                  studio,
                  track,
                  anchor,
                  playbackOptions: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PositionClock extends StatelessWidget {
  const _PositionClock({required this.studio});

  final StudioController studio;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: studio.timeline,
    builder: (context, value, _) => SizedBox(
      width: 44,
      child: Text(
        clockText(value.position),
        maxLines: 1,
        style: mono(12, color: palette(context).muted),
      ),
    ),
  );
}

class _DurationClock extends StatelessWidget {
  const _DurationClock({required this.studio});

  final StudioController studio;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: studio.timeline,
    builder: (context, value, _) => SizedBox(
      width: 44,
      child: Text(
        studio.trial ? '试听 ${clockText(value.total)}' : clockText(value.total),
        maxLines: 1,
        textAlign: TextAlign.right,
        style: mono(12, color: palette(context).muted),
      ),
    ),
  );
}

/// 全屏背景：当前封面放大并 heavily 模糊，叠主题色蒙层。
class _VinylBackdrop extends StatefulWidget {
  const _VinylBackdrop({required this.track, required this.backend});

  final StudioTrack track;
  final StudioBackend backend;

  @override
  State<_VinylBackdrop> createState() => _VinylBackdropState();
}

class _VinylBackdropState extends State<_VinylBackdrop> {
  Future<Uri?> _resolve() => widget.backend.artwork(widget.track, online: true);
  late Future<Uri?> _file = _resolve();

  @override
  void didUpdateWidget(_VinylBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != widget.track.id ||
        oldWidget.track.art != widget.track.art ||
        oldWidget.backend != widget.backend) {
      _file = _resolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = palette(context);
    final placeholder = ColoredBox(color: colors.paper);
    final pixels = (720 * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
      96,
      1600,
    );
    final remote = CloudArt(
      cloudThumbnail(widget.track.art, 720),
      pixels: pixels,
      placeholder: placeholder,
    );
    final image = FutureBuilder<Uri?>(
      future: _file,
      builder: (context, result) {
        final uri = result.data;
        if (uri == null) {
          return result.connectionState == ConnectionState.done
              ? remote
              : placeholder;
        }
        return Image.file(
          File.fromUri(uri),
          fit: BoxFit.cover,
          cacheWidth: pixels,
          errorBuilder: (_, error, stack) => remote,
          frameBuilder: (context, child, frame, sync) =>
              artworkFrame(context, child, frame, sync, placeholder),
        );
      },
    );
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
      child: Transform.scale(scale: 1.22, child: SizedBox.expand(child: image)),
    );
  }
}

/// 黑胶唱片：刻纹盘面 + 中央圆形封面，播放时随时间轴旋转。
class VinylDisc extends StatefulWidget {
  const VinylDisc({
    super.key,
    required this.studio,
    required this.track,
    required this.size,
  });

  final StudioController studio;
  final StudioTrack track;
  final double size;

  @override
  State<VinylDisc> createState() => VinylDiscState();
}

class VinylDiscState extends State<VinylDisc> {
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
  Widget build(BuildContext context) {
    final label = widget.size * .66, spindle = math.max(5.0, widget.size * .02);
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 唱片落地的投影。
          Container(
            width: widget.size * .96,
            height: widget.size * .96,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x73000000),
                  blurRadius: 46,
                  offset: Offset(0, 24),
                ),
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 14,
                  offset: Offset(0, 8),
                ),
              ],
            ),
          ),
          AnimatedRotation(
            turns: quiet(context) ? 0 : angle,
            duration: motionTime(context, 200),
            curve: Curves.linear,
            child: ClipOval(
              child: SizedBox.square(
                dimension: widget.size,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const CustomPaint(painter: _VinylGroovePainter()),
                    Center(
                      child: ClipOval(
                        child: RecordArt(
                          widget.track,
                          backend: widget.studio.backend,
                          online: true,
                          size: label,
                          radius: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // 轴心（不随唱片旋转）。
          IgnorePointer(
            child: Container(
              width: spindle,
              height: spindle,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xffe9e7e0),
                border: Border.all(color: const Color(0x73000000), width: 1),
                boxShadow: const [
                  BoxShadow(color: Color(0x66000000), blurRadius: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 盘面绘制：径向渐变的黑胶底、两道扫光、细密同心刻纹与外缘高光。
class _VinylGroovePainter extends CustomPainter {
  const _VinylGroovePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2;
    final bounds = Rect.fromCircle(center: center, radius: radius);

    final base = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xff34343a), Color(0xff16161a), Color(0xff0a0a0d)],
        stops: [0, .72, 1],
      ).createShader(bounds);
    canvas.drawCircle(center, radius, base);

    final sheen = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: const [
          Color(0x00ffffff),
          Color(0x12ffffff),
          Color(0x00ffffff),
          Color(0x09ffffff),
          Color(0x00ffffff),
        ],
        stops: const [0, .18, .42, .68, 1],
        transform: GradientRotation(-math.pi / 3),
      ).createShader(bounds);
    canvas.drawCircle(center, radius, sheen);

    final groove = Paint()..style = PaintingStyle.stroke;
    final step = math.max(1.2, radius * .009);
    var index = 0;
    for (var r = radius * .70; r <= radius * .94; r += step, index++) {
      groove
        ..strokeWidth = 1
        ..color = index.isEven
            ? const Color(0x2b000000)
            : const Color(0x0dffffff);
      canvas.drawCircle(center, r, groove);
    }

    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, radius * .008)
      ..color = const Color(0x2effffff);
    canvas.drawCircle(center, radius - rim.strokeWidth, rim);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x66000000);
    canvas.drawCircle(center, radius - .5, edge);

    final labelRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, radius * .006)
      ..color = const Color(0x26ffffff);
    canvas.drawCircle(center, radius * .68 + 1, labelRing);
  }

  @override
  bool shouldRepaint(_VinylGroovePainter oldDelegate) => false;
}
