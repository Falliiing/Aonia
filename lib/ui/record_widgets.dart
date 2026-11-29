import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../studio/backend.dart';
import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'song_comments.dart';
import 'social_widgets.dart';

class RecordArt extends StatefulWidget {
  const RecordArt(
    this.track, {
    super.key,
    required this.backend,
    this.online = false,
    this.size = 48,
    this.radius = 12,
  });
  final StudioTrack track;
  final StudioBackend backend;
  final bool online;
  final double size, radius;
  @override
  State<RecordArt> createState() => _RecordArtState();
}

class _RecordArtState extends State<RecordArt> {
  StudioTrack get track => widget.track;
  double get size => widget.size;
  Future<Uri?>? _resolve() => track.origin == TrackOrigin.session
      ? null
      : widget.backend.artwork(track, online: widget.online);
  late Future<Uri?>? local = _resolve();
  @override
  void didUpdateWidget(RecordArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.id != track.id ||
        oldWidget.track.art != track.art ||
        oldWidget.online != widget.online ||
        oldWidget.backend != widget.backend) {
      local = _resolve();
    }
  }

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xff496c63),
      Color(0xff805948),
      Color(0xff585c78),
      Color(0xff71545f),
    ];
    final color =
        colors[track.id.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
            colors.length];
    final placeholder = ColoredBox(
      color: color,
      child: Center(
        child: Icon(
          Icons.album_outlined,
          size: size * .57,
          color: const Color(0xfff0ecd9),
        ),
      ),
    );
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(
      48,
      1024,
    );
    final art = track.art;
    Widget from(ImageProvider provider) => Image(
      image: ResizeImage.resizeIfNeeded(pixels, null, provider),
      fit: BoxFit.cover,
      errorBuilder: (_, error, stack) => placeholder,
      frameBuilder: (context, child, frame, sync) =>
          frame == null ? placeholder : child,
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: SizedBox.square(
          dimension: size,
          child: track.origin == TrackOrigin.session && art != null
              ? from(AssetImage(art))
              : local == null
              ? placeholder
              : FutureBuilder<Uri?>(
                  key: ValueKey(track.id),
                  future: local,
                  builder: (context, snapshot) => snapshot.data == null
                      ? placeholder
                      : from(FileImage(File.fromUri(snapshot.data!))),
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
  final bool compact;
  final bool onlineArt;
  @override
  Widget build(BuildContext context) {
    final active = track.id == studio.current?.id;
    final isPlaying = active && studio.playing;
    final liked = studio.liked(track);
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: line, width: .75)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label:
                  '${isPlaying ? '暂停' : '播放'} ${track.title}，${track.credit}',
              child: InkWell(
                key: ValueKey('track-${track.id}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => studio.toggle(track, playlist),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      if (!compact) ...[
                        SizedBox(
                          width: 25,
                          child: active
                              ? Icon(
                                  isPlaying
                                      ? Icons.graphic_eq_rounded
                                      : Icons.pause_rounded,
                                  size: 16,
                                  color: pine,
                                )
                              : Text(
                                  (order + 1).toString().padLeft(2, '0'),
                                  style: mono(11),
                                ),
                        ),
                        const SizedBox(width: 5),
                      ],
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          RecordArt(
                            track,
                            backend: studio.backend,
                            online: onlineArt,
                            size: compact ? 40 : 46,
                          ),
                          if (compact && active)
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isPlaying
                                    ? Icons.graphic_eq_rounded
                                    : Icons.pause_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              track.title,
                              style: type(
                                16,
                                weight: FontWeight.w700,
                                color: active ? pine : ink,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              track.credit,
                              style: type(12, color: muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (!compact && track.duration > Duration.zero)
                        Text(clockText(track.duration), style: mono(12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (track.origin == TrackOrigin.cloud)
            RoundTool(
              key: ValueKey('comments-${track.id}'),
              label: '歌曲评论',
              icon: Icons.chat_bubble_outline_rounded,
              iconSize: 17,
              color: muted,
              onTap: () => openSocial(
                context,
                SongCommentsPage(studio: studio, song: track),
              ),
            ),
          RoundTool(
            key: ValueKey('heart-${track.id}'),
            label: '${liked ? '取消喜欢' : '喜欢'} ${track.title}',
            icon: liked
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: liked ? pine : muted,
            iconSize: 18,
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
        child: Text(title, style: type(22, weight: FontWeight.w700)),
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
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, color: muted, size: 32),
        const SizedBox(height: 12),
        Text(
          text,
          style: type(16, color: muted),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[
          const SizedBox(height: 12),
          TextButton(onPressed: onTap, child: Text(action!)),
        ],
      ],
    ),
  );
}

class FeatureSleeve extends StatelessWidget {
  const FeatureSleeve({
    super.key,
    required this.index,
    required this.onBrowse,
    required this.studio,
  });
  final int index;
  final ValueChanged<int> onBrowse;
  final StudioController studio;
  @override
  Widget build(BuildContext context) {
    final track = sessions[index];
    final playing = studio.playing && studio.current?.id == track.id;
    return LayoutBuilder(
      builder: (context, bounds) {
        final small = bounds.maxWidth < 430;
        return AspectRatio(
          aspectRatio: small ? 1.54 : 2.08,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: GestureDetector(
              onHorizontalDragEnd: (details) {
                final speed = details.primaryVelocity ?? 0;
                if (speed.abs() > 140) {
                  onBrowse((index + (speed < 0 ? 1 : -1)) % sessions.length);
                }
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: motionTime(context, 230),
                      layoutBuilder: (current, old) => Stack(
                        fit: StackFit.expand,
                        children: [...old, ?current],
                      ),
                      child: Image.asset(
                        track.art!,
                        key: ValueKey(track.id),
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, .18),
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x570b201a),
                          Color(0x00071b17),
                          Color(0xb50a1d1a),
                        ],
                        stops: [0, .37, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: small ? 18 : 25,
                    top: small ? 16 : 21,
                    child: Row(
                      children: [
                        Container(
                          height: 8,
                          width: 8,
                          decoration: const BoxDecoration(
                            color: acid,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'FIELD SESSIONS',
                          style: mono(11, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 9,
                    top: 4,
                    child: Row(
                      children: [
                        Text(
                          '${(index + 1).toString().padLeft(2, '0')} / 03',
                          style: mono(11, color: Colors.white),
                        ),
                        RoundTool(
                          key: const ValueKey('next-sleeve'),
                          label: '下一张封面',
                          icon: Icons.arrow_forward_rounded,
                          color: Colors.white,
                          iconSize: 18,
                          onTap: () => onBrowse((index + 1) % 3),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: small ? 18 : 25,
                    right: small ? 72 : 88,
                    bottom: small ? 18 : 23,
                    child: softSwap(
                      context,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        key: ValueKey(track.id),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            track.english,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Georgia',
                              fontFamilyFallback: const [
                                'Times New Roman',
                                'serif',
                              ],
                              fontStyle: FontStyle.italic,
                              fontSize: small ? 40 : 57,
                              height: .99,
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${track.title}   /   ${track.credit}',
                            style: type(
                              13,
                              color: Colors.white,
                              weight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: small ? 16 : 23,
                    bottom: small ? 17 : 23,
                    child: RoundTool(
                      key: const ValueKey('feature-play'),
                      label: '${playing ? '暂停' : '播放'} ${track.title}',
                      icon: playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      fill: acid,
                      size: small ? 46 : 54,
                      iconSize: 30,
                      onTap: () => studio.toggle(track, sessions),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.studio, required this.onOpen});
  final StudioController studio;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final current = studio.current!;
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x220a271a),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Row(
        children: [
          Expanded(
            child: SpringTap(
              key: const ValueKey('open-player'),
              label: '展开播放器',
              onTap: onOpen,
              hint: false,
              child: Row(
                children: [
                  softSwap(
                    context,
                    child: RecordArt(
                      current,
                      backend: studio.backend,
                      online: true,
                      key: ValueKey(current.id),
                      size: 43,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: softSwap(
                      context,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        key: ValueKey(current.id),
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.title,
                            style: type(
                              15,
                              color: Colors.white,
                              weight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            current.credit,
                            style: type(11, color: const Color(0xffced9c8)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          RoundTool(
            label: studio.playing ? '暂停播放' : '继续播放',
            icon: studio.playing
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded,
            onTap: () => studio.toggle(current, studio.queue),
            color: acid,
          ),
          RoundTool(
            label: '下一首',
            icon: Icons.skip_next_rounded,
            onTap: studio.queue.length < 2 ? null : () => studio.skip(1),
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
