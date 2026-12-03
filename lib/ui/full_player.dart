import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import '../studio/controller.dart';
import '../studio/track.dart';
import 'album_backdrop.dart';
import 'cover_swipe.dart';
import 'design.dart';
import 'artist_page.dart';
import 'lyric_view.dart';
import 'player_ambience.dart';
import 'record_widgets.dart';
import 'record_sleeve.dart';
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
          final mobile =
              defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS;
          final phoneLandscape =
              mobile &&
              MediaQuery.orientationOf(context) == Orientation.landscape &&
              MediaQuery.sizeOf(context).shortestSide < 600;
          final heading = Row(
            children: [
              Icon(CupertinoIcons.waveform, color: colors.accent, size: 20),
              const SizedBox(width: 10),
              Text('正在播放', style: type(15, color: colors.muted)),
              const Spacer(),
              RoundTool(
                key: const ValueKey('exit-fullscreen'),
                label: '退出全屏',
                icon: CupertinoIcons.fullscreen_exit,
                iconSize: 26,
                size: 48,
                onTap: () => Navigator.pop(context),
              ),
            ],
          );
          return GlassPage(
            color: colors.paper,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AlbumBackdrop(art: track.art),
                PlayerAmbience(playing: studio.playing),
                SafeArea(
                  child: Column(
                    children: [
                      if (!phoneLandscape)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: heading,
                        ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final wide =
                                MediaQuery.orientationOf(context) ==
                                    Orientation.landscape &&
                                (mobile || box.maxWidth >= 650);
                            final low =
                                wide && (box.maxHeight < 410 || phoneLandscape);
                            final cover = LayoutBuilder(
                              builder: (context, area) {
                                final size = math.max(
                                  0.0,
                                  math.min(
                                    440.0,
                                    math.min(
                                      (area.maxWidth - 36) / 1.24,
                                      area.maxHeight -
                                          126 -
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
                                        vinyl: true,
                                      ),
                                    SizedBox(height: size < 170 ? 5 : 17),
                                    Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: type(23, weight: FontWeight.w700),
                                    ),
                                    ArtistByline(track, studio),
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
                                      fullscreen: true,
                                    ),
                                  ],
                                );
                              },
                            );
                            final lyrics = TrackLyrics(
                              key: ValueKey(track.id),
                              density: low
                                  ? LyricDensity.landscape
                                  : wide
                                  ? LyricDensity.spacious
                                  : LyricDensity.standard,
                              centered: low,
                              studio: studio,
                              track: track,
                            );
                            return Padding(
                              padding: EdgeInsets.fromLTRB(
                                low
                                    ? 18
                                    : wide
                                    ? 42
                                    : 10,
                                0,
                                low
                                    ? 16
                                    : wide
                                    ? 42
                                    : 10,
                                8,
                              ),
                              child: wide
                                  ? Row(
                                      children: [
                                        Expanded(
                                          flex: low ? 4 : 1,
                                          child: low
                                              ? _LandscapeDeck(
                                                  studio,
                                                  track,
                                                  compact: phoneLandscape,
                                                )
                                              : cover,
                                        ),
                                        SizedBox(width: low ? 16 : 38),
                                        Expanded(
                                          flex: low ? 6 : 1,
                                          child: phoneLandscape
                                              ? Column(
                                                  children: [
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            left: 14,
                                                          ),
                                                      child: heading,
                                                    ),
                                                    Expanded(child: lyrics),
                                                  ],
                                                )
                                              : lyrics,
                                        ),
                                      ],
                                    )
                                  : Column(
                                      children: [
                                        Padding(
                                          key: const ValueKey(
                                            'portrait-song-header',
                                          ),
                                          padding: const EdgeInsets.fromLTRB(
                                            12,
                                            8,
                                            8,
                                            6,
                                          ),
                                          child: Row(
                                            children: [
                                              CoverSwipe.forStudio(
                                                studio,
                                                child: RecordArt(
                                                  track,
                                                  backend: studio.backend,
                                                  online: true,
                                                  size: box.maxHeight >= 560
                                                      ? 82
                                                      : 64,
                                                  radius: 18,
                                                ),
                                              ),
                                              const SizedBox(width: 16),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      track.title,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: type(
                                                        23,
                                                        weight: FontWeight.w700,
                                                      ),
                                                    ),
                                                    ArtistByline(
                                                      track,
                                                      studio,
                                                      size: 16,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Expanded(child: lyrics),
                                        PlayerProgress(
                                          key: ValueKey(track.id),
                                          studio: studio,
                                          controlKey: 'full-progress',
                                        ),
                                        TransportControls(
                                          studio: studio,
                                          fullscreen: true,
                                        ),
                                      ],
                                    ),
                            );
                          },
                        ),
                      ),
                      if (phoneLandscape)
                        Padding(
                          key: const ValueKey('landscape-transport-rail'),
                          padding: const EdgeInsets.fromLTRB(21, 0, 15, 5),
                          child: Row(
                            children: [
                              Expanded(
                                child: PlayerProgress(
                                  key: ValueKey(track.id),
                                  studio: studio,
                                  compact: true,
                                  controlKey: 'full-progress',
                                ),
                              ),
                              const SizedBox(width: 8),
                              TransportControls(
                                studio: studio,
                                fullscreen: true,
                                compact: true,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _LandscapeDeck extends StatelessWidget {
  const _LandscapeDeck(this.studio, this.track, {this.compact = false});
  final StudioController studio;
  final StudioTrack track;
  final bool compact;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: LayoutBuilder(
          builder: (context, space) {
            final edge = math.max(
              1.0,
              math.min(
                compact ? 260.0 : 360.0,
                math.min((space.maxWidth - 12) / 1.18, space.maxHeight - 14),
              ),
            );
            return Align(
              alignment: compact ? const Alignment(0, .35) : Alignment.center,
              child: TiltCover(
                key: const ValueKey('landscape-cover'),
                track: track,
                studio: studio,
                size: edge,
                vinyl: true,
              ),
            );
          },
        ),
      ),
      Padding(
        key: const ValueKey('landscape-byline'),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              flex: 3,
              child: Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type(17, weight: FontWeight.w700),
              ),
            ),
            if (track.credit.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Text(
                  '·',
                  style: type(13, color: palette(context).muted),
                ),
              ),
              Flexible(flex: 2, child: ArtistByline(track, studio, size: 13)),
            ],
          ],
        ),
      ),
      if (!compact) ...[
        PlayerProgress(
          studio: studio,
          controlKey: 'full-progress',
          key: ValueKey(track.id),
        ),
        TransportControls(studio: studio, fullscreen: true),
      ],
    ],
  );
}

class TiltCover extends StatelessWidget {
  const TiltCover({
    super.key,
    required this.track,
    required this.studio,
    required this.size,
    this.vinyl = false,
  });
  final StudioTrack track;
  final StudioController studio;
  final double size;
  final bool vinyl;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(right: vinyl ? size * .20 : 0),
    child: SizedBox.square(
      dimension: size,
      child: CoverSwipe.forStudio(
        studio,
        child: RecordSleeve(
          key: ValueKey(track.id),
          vinyl: vinyl,
          playing: studio.playing && studio.current?.id == track.id,
          timeline: studio.timeline,
          cover: RecordArt(
            track,
            backend: studio.backend,
            online: true,
            size: size,
            radius: 0,
          ),
        ),
      ),
    ),
  );
}
