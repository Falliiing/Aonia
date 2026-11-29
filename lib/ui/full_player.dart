import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../studio/controller.dart';
import '../studio/track.dart';
import 'design.dart';
import 'record_widgets.dart';
import 'sheets.dart';
import 'window_chrome.dart';

Future<void> openFullPlayer(
  BuildContext context,
  StudioController studio,
) async {
  Future<void> fullscreen(bool value) async {
    if (Platform.isWindows) {
      try {
        await windowChannel.invokeMethod('fullscreen', value);
      } on MissingPluginException {
        return;
      }
    }
    if (Platform.isAndroid) {
      await SystemChrome.setEnabledSystemUIMode(
        value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    }
  }

  final entering = fullscreen(true);
  try {
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: motionTime(context, 300),
        reverseTransitionDuration: motionTime(context, 240),
        transitionsBuilder: (_, animation, secondary, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(
              begin: .965,
              end: 1.0,
            ).animate(animation.drive(CurveTween(curve: cleanEase))),
            child: child,
          ),
        ),
        pageBuilder: (_, animation, secondary) => _FullPlayer(studio),
      ),
    );
  } finally {
    await entering;
    await fullscreen(false);
  }
}

class _FullPlayer extends StatelessWidget {
  const _FullPlayer(this.studio);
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
          final track = studio.current, colors = palette(context);
          if (track == null) return const SizedBox.shrink();
          return GlassPage(
            color: colors.paper,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.waveform,
                          color: colors.accent,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text('正在播放', style: type(15, color: colors.muted)),
                        const Spacer(),
                        RoundTool(
                          key: const ValueKey('exit-fullscreen'),
                          label: '退出全屏',
                          icon: CupertinoIcons.fullscreen_exit,
                          onTap: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final wide =
                            box.maxWidth > box.maxHeight && box.maxWidth >= 650;
                        final cover = LayoutBuilder(
                          builder: (context, area) {
                            final size = math.max(
                              0.0,
                              math.min(
                                440.0,
                                math.min(
                                  area.maxWidth - 32,
                                  area.maxHeight -
                                      108 -
                                      MediaQuery.textScalerOf(context)
                                          .scale(49),
                                ),
                              ),
                            );
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (size > 12)
                                  TiltCover(
                                    track: track,
                                    studio: studio,
                                    size: size,
                                  ),
                                const SizedBox(height: 10),
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type(20, weight: FontWeight.w700),
                                ),
                                Text(
                                  track.credit,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: type(13, color: colors.muted),
                                ),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  child: PlayerProgress(
                                    key: ValueKey(track.id),
                                    studio: studio,
                                    controlKey: 'full-progress',
                                  ),
                                ),
                                TransportControls(
                                  studio: studio,
                                  compact: true,
                                ),
                              ],
                            );
                          },
                        );
                        final lyrics = TrackLyrics(
                          key: ValueKey(track.id),
                          studio: studio,
                          track: track,
                        );
                        return Padding(
                          padding: EdgeInsets.fromLTRB(
                            wide ? 42 : 10,
                            0,
                            wide ? 42 : 10,
                            8,
                          ),
                          child: wide
                              ? Row(
                                  children: [
                                    Expanded(child: cover),
                                    const SizedBox(width: 38),
                                    Expanded(child: lyrics),
                                  ],
                                )
                              : Column(
                                  children: [
                                    Expanded(flex: 6, child: cover),
                                    Expanded(flex: 4, child: lyrics),
                                  ],
                                ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class TiltCover extends StatefulWidget {
  const TiltCover({
    super.key,
    required this.track,
    required this.studio,
    required this.size,
  });
  final StudioTrack track;
  final StudioController studio;
  final double size;
  @override
  State<TiltCover> createState() => _TiltCoverState();
}

class _TiltCoverState extends State<TiltCover> {
  Offset target = Offset.zero;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onHover: (event) {
      if (!quiet(context)) {
        setState(
          () => target =
              event.localPosition / widget.size * 2 - const Offset(1, 1),
        );
      }
    },
    onExit: (_) => setState(() => target = Offset.zero),
    child: TweenAnimationBuilder<Offset>(
      tween: Tween(end: quiet(context) ? Offset.zero : target),
      duration: motionTime(context, 220),
      curve: cleanEase,
      builder: (context, tilt, child) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, -.0012)
          ..rotateX(-tilt.dy * .13)
          ..rotateY(tilt.dx * .13),
        child: child,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: const [
            BoxShadow(
              blurRadius: 22,
              color: Color(0x35182437),
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: RecordArt(
          widget.track,
          backend: widget.studio.backend,
          online: true,
          size: widget.size,
          radius: 32,
        ),
      ),
    ),
  );
}
