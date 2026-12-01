import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';

import '../library/local_player.dart';
import 'backend.dart';
import 'controller.dart';
import 'track.dart';

typedef MediaFrame = ({
  String? id,
  String title,
  String artist,
  String album,
  Uri? art,
  Duration total,
  Duration position,
  bool playing,
  bool previous,
  bool next,
  bool finished,
});

abstract interface class SystemTransport {
  void publish(MediaFrame frame);
}

class SystemPlayback {
  SystemPlayback(this.studio, this.transport, {Stream<void>? noisyRoutes}) {
    routeChanges = noisyRoutes?.listen((_) {
      if (studio.playing || studio.switchingTrack) {
        unawaited(studio.setSystemPlaying(false));
      }
    });
    studio.addListener(sync);
    studio.timeline.addListener(sync);
    sync();
  }
  final StudioController studio;
  final SystemTransport transport;
  StreamSubscription<void>? routeChanges;
  final elapsed = Stopwatch()..start();
  MediaFrame? last;
  String? trackId;
  Uri? art;
  bool closed = false;
  int generation = 0;

  void sync() {
    if (closed || studio.switchingTrack) return;
    final track = studio.current;
    if (trackId != track?.id) {
      trackId = track?.id;
      art = null;
      final version = ++generation;
      if (track != null) unawaited(loadArt(track, version));
    }
    final time = studio.timeline.value;
    final frame = (
      id: track?.id,
      title: track?.title ?? '',
      artist: track?.credit ?? '',
      album: track?.album ?? '',
      art: art,
      total: time.total,
      position: time.position,
      playing: studio.playing,
      previous: studio.privateFm
          ? studio.queue.indexWhere((item) => item.id == trackId) > 0
          : studio.queue.length > 1,
      next: studio.privateFm || studio.queue.length > 1,
      finished: studio.phase == PlaybackPhase.completed,
    );
    final old = last;
    if (old != null &&
        old.id == frame.id &&
        old.title == frame.title &&
        old.artist == frame.artist &&
        old.album == frame.album &&
        old.art == frame.art &&
        old.playing == frame.playing &&
        old.total == frame.total &&
        old.previous == frame.previous &&
        old.next == frame.next &&
        old.finished == frame.finished) {
      final expected =
          old.position + (old.playing ? elapsed.elapsed : Duration.zero);
      if ((expected - frame.position).abs() <
          const Duration(milliseconds: 750)) {
        return;
      }
    }
    last = frame;
    elapsed.reset();
    transport.publish(frame);
  }

  Future<void> loadArt(StudioTrack track, int version) async {
    try {
      final file = await studio.backend.artwork(track, online: true);
      if (closed || version != generation || file?.scheme != 'file') return;
      art = file;
      sync();
    } on Exception {
      return;
    }
  }

  void dispose() {
    closed = true;
    unawaited(routeChanges?.cancel());
    studio.removeListener(sync);
    studio.timeline.removeListener(sync);
    elapsed.stop();
  }
}

class WindowsTransport implements SystemTransport {
  WindowsTransport(this.studio) {
    channel.setMethodCallHandler((call) async {
      if (call.method != 'control') return;
      final track = studio.current;
      if (track == null) return;
      switch (call.arguments) {
        case 'previous':
          await studio.skip(-1);
        case 'next':
          await studio.skip(1);
        case 'toggle':
          await studio.toggle(track, studio.queue);
      }
    });
  }
  static const channel = MethodChannel('aonia/taskbar');
  final StudioController studio;
  Map<String, Object?>? previous;
  @override
  void publish(MediaFrame frame) {
    final data = {
      'id': frame.id,
      'title': frame.title,
      'artist': frame.artist,
      'playing': frame.playing,
      'art': frame.art?.toFilePath(),
      'previous': frame.previous,
      'next': frame.next,
    };
    final old = previous;
    if (old != null &&
        data.entries.every((entry) => entry.value == old[entry.key])) {
      return;
    }
    previous = data;
    unawaited(
      channel.invokeMethod<void>('update', data).catchError((Object _) {}),
    );
  }

  void dispose() => channel.setMethodCallHandler(null);
}

class AndroidTransport extends BaseAudioHandler implements SystemTransport {
  late StudioController studio;
  bool engaged = false;
  @override
  void publish(MediaFrame frame) {
    if (frame.playing) engaged = true;
    if (frame.id == null || !engaged) {
      if (engaged) {
        engaged = false;
        mediaItem.add(null);
        unawaited(super.stop());
      }
      return;
    }
    final item = mediaItem.valueOrNull;
    if (item?.id != frame.id ||
        item?.title != frame.title ||
        item?.artist != frame.artist ||
        item?.album != frame.album ||
        item?.duration != frame.total ||
        item?.artUri != frame.art) {
      mediaItem.add(
        MediaItem(
          id: frame.id!,
          title: frame.title,
          album: frame.album,
          artist: frame.artist,
          artUri: frame.art,
          duration: frame.total,
        ),
      );
    }
    final controls = [
      if (frame.previous) MediaControl.skipToPrevious,
      frame.playing ? MediaControl.pause : MediaControl.play,
      if (frame.next) MediaControl.skipToNext,
    ];
    playbackState.add(
      PlaybackState(
        controls: controls,
        androidCompactActionIndices: List.generate(
          controls.length,
          (index) => index,
        ),
        systemActions: {
          MediaAction.play,
          MediaAction.pause,
          MediaAction.playPause,
          if (frame.total > Duration.zero) MediaAction.seek,
        },
        processingState: frame.finished
            ? AudioProcessingState.completed
            : AudioProcessingState.ready,
        playing: frame.playing,
        updatePosition: frame.position,
      ),
    );
  }

  @override
  Future<void> play() async {
    final track = studio.current;
    if (track == null || studio.playing) return;
    final old = playbackState.value;
    if (!engaged) {
      mediaItem.add(_recentItem(track));
      playbackState.add(
        old.copyWith(
          processingState: AudioProcessingState.loading,
          playing: true,
        ),
      );
    }
    await studio.setSystemPlaying(true);
    if (!studio.playing && !engaged) {
      playbackState.add(old.copyWith(playing: false));
    }
  }

  MediaItem _recentItem(StudioTrack track) => MediaItem(
    id: track.id,
    title: track.title,
    artist: track.credit,
    album: track.album,
    duration: track.duration,
    artUri: track.art == null ? null : Uri.tryParse(track.art!),
  );

  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) async {
    final track = studio.current;
    if (parentMediaId != AudioService.recentRootId || track == null) return [];
    final item = mediaItem.valueOrNull;
    return [if (item?.id == track.id) item! else _recentItem(track)];
  }

  @override
  Future<void> playFromMediaId(
    String mediaId, [
    Map<String, dynamic>? extras,
  ]) async {
    if (mediaId == studio.current?.id) await play();
  }

  @override
  Future<void> playMediaItem(MediaItem mediaItem) =>
      playFromMediaId(mediaItem.id);
  @override
  Future<void> pause() => studio.setSystemPlaying(false);
  @override
  Future<void> seek(Duration position) => studio.seek(position);
  @override
  Future<void> skipToPrevious() => studio.skip(-1);
  @override
  Future<void> skipToNext() => studio.skip(1);
  @override
  Future<void> stop() async {
    await pause();
    engaged = false;
    mediaItem.add(null);
    await super.stop();
  }
}

Future<StudioController>? _mobile;
Future<StudioController> androidPlayback() =>
    _mobile ??= _startAndroid().onError((error, stack) {
      _mobile = null;
      Error.throwWithStackTrace(error!, stack);
    });
Future<StudioController> _startAndroid() async {
  final studio = StudioController(await openStudio());
  try {
    await studio.initialize();
    final transport = await AudioService.init<AndroidTransport>(
      builder: () => AndroidTransport()..studio = studio,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.aonia.aonia.playback',
        androidNotificationChannelName: '音乐播放',
        androidNotificationIcon: 'drawable/ic_stat_music',
        androidStopForegroundOnPause: false,
        artDownscaleWidth: 512,
        artDownscaleHeight: 512,
      ),
    );
    SystemPlayback(
      studio,
      transport,
      noisyRoutes: const EventChannel('aonia/audio-route')
          .receiveBroadcastStream()
          .where((event) => event == 'noisy')
          .map<void>((_) {}),
    );
    return studio;
  } catch (_) {
    studio.dispose();
    rethrow;
  }
}
