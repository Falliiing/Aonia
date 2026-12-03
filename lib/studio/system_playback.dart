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
  double speed,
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
    if (closed) return;
    if (studio.preparingTrack case final track?) {
      if (transport case final AndroidTransport mobile) {
        if (mobile.prepareTrack(track)) last = null;
      }
      return;
    }
    // A natural track boundary is not a pause. Keep the existing foreground
    // service while the next source is negotiated, including with no UI.
    if (studio.advancingQueue && studio.phase == PlaybackPhase.completed) {
      return;
    }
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
      previous: studio.canSkip(-1),
      next: studio.canSkip(1),
      finished: studio.phase == PlaybackPhase.completed,
      speed: studio.effectiveSpeed,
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
        old.finished == frame.finished &&
        old.speed == frame.speed) {
      final expected =
          old.position +
          (old.playing ? elapsed.elapsed * old.speed : Duration.zero);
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
      switch (call.arguments) {
        case 'previous':
          await studio.skip(-1);
        case 'next':
          await studio.skip(1);
        case 'toggle':
          await studio.togglePlayback();
        case 'play':
          await studio.setSystemPlaying(true);
        case 'pause':
          await studio.setSystemPlaying(false);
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
      'album': frame.album,
      'playing': frame.playing,
      'finished': frame.finished,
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
  AndroidTransport({this.probeInterval = const Duration(milliseconds: 2200)});
  final Duration probeInterval;
  late StudioController studio;
  bool engaged = false;
  int _request = 0;
  int? _pauseRequest;
  bool _requestedPlay = false;
  Future<void> _buttonCommands = Future.value();

  bool prepareTrack(StudioTrack track) {
    if (playbackState.value.playing) return false;
    // Take the foreground while the user is still in the app, before a slow
    // stream lookup can cross the lock-screen boundary on Android 12+.
    mediaItem.add(_recentItem(track, includeArt: false));
    playbackState.add(
      PlaybackState(
        controls: [MediaControl.pause],
        androidCompactActionIndices: const [0],
        processingState: AudioProcessingState.loading,
        playing: true,
      ),
    );
    return true;
  }

  @override
  void publish(MediaFrame frame) {
    if (frame.playing) engaged = true;
    if (frame.id == null || !engaged) {
      if (engaged || playbackState.value.playing) {
        engaged = false;
        mediaItem.add(null);
        playbackState.add(PlaybackState());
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
        speed: frame.speed,
      ),
    );
  }

  @override
  Future<void> play() async {
    final track = studio.current;
    if (track == null || studio.playing && _pauseRequest == null) return;
    final request = ++_request;
    _requestedPlay = true;
    final position = studio.timeline.value.position;
    final old = playbackState.value;
    if (!engaged) mediaItem.add(_recentItem(track, includeArt: false));
    playbackState.add(
      old.copyWith(
        processingState: AudioProcessingState.loading,
        playing: true,
      ),
    );
    await studio.setSystemPlaying(true);
    if (request != _request) return;
    if (!studio.playing) {
      if (!engaged) mediaItem.add(null);
      if (playbackState.value.playing) {
        playbackState.add(old.copyWith(playing: false));
      }
    } else if (studio.backend.output case final PlaybackPositionProbe output) {
      unawaited(_confirm(request, track, position, output));
    }
  }

  Future<void> _confirm(
    int request,
    StudioTrack track,
    Duration saved,
    PlaybackPositionProbe output,
  ) async {
    bool current() =>
        _request == request &&
        _requestedPlay &&
        studio.current == track &&
        studio.playing &&
        !studio.switchingTrack;
    Future<Duration?> read() async {
      try {
        return await output.decoderPosition().timeout(
          const Duration(milliseconds: 650),
        );
      } on Exception {
        return null;
      }
    }

    for (var attempt = 0; attempt < 2 && current(); attempt++) {
      final before = await read();
      await Future<void>.delayed(probeInterval);
      if (!current()) return;
      final after = await read();
      if (!current() || after != null && after > (before ?? Duration.zero)) {
        return;
      }
      if (attempt == 0) {
        await studio.recoverSystemOutput(
          track,
          before != null && before > Duration.zero ? before : saved,
          current,
        );
      } else {
        await pause();
        if (_request == request + 1 &&
            !_requestedPlay &&
            studio.current == track) {
          studio.notifyUser('系统音频输出未恢复，请检查输出设备后重试');
        }
      }
    }
  }

  MediaItem _recentItem(StudioTrack track, {bool includeArt = true}) =>
      MediaItem(
        id: track.id,
        title: track.title,
        artist: track.credit,
        album: track.album,
        duration: track.duration,
        artUri: includeArt && track.art != null
            ? Uri.tryParse(track.art!)
            : null,
      );

  @override
  Future<List<MediaItem>> getChildren(
    String parentMediaId, [
    Map<String, dynamic>? options,
  ]) async {
    final track = studio.current;
    if (track == null ||
        parentMediaId != AudioService.recentRootId &&
            parentMediaId != AudioService.browsableRootId) {
      return [];
    }
    final item = mediaItem.valueOrNull;
    return [if (item?.id == track.id) item! else _recentItem(track)];
  }

  @override
  Future<MediaItem?> getMediaItem(String mediaId) async {
    final track = studio.current;
    return track != null && track.id == mediaId ? _recentItem(track) : null;
  }

  @override
  Future<void> playFromSearch(
    String query, [
    Map<String, dynamic>? extras,
  ]) async {
    if (query.trim().isEmpty || query == studio.current?.title) await play();
  }

  @override
  Future<void> playFromMediaId(
    String mediaId, [
    Map<String, dynamic>? extras,
  ]) async {
    if (mediaId == studio.current?.id || mediaId == AudioService.recentRootId) {
      await play();
    }
  }

  @override
  Future<void> playMediaItem(MediaItem mediaItem) =>
      playFromMediaId(mediaItem.id);
  @override
  Future<void> pause() async {
    final request = _pauseRequest = ++_request;
    _requestedPlay = false;
    try {
      await studio.setSystemPlaying(false);
    } finally {
      if (_pauseRequest == request) _pauseRequest = null;
    }
    if (request == _request && !studio.playing && playbackState.value.playing) {
      playbackState.add(
        playbackState.value.copyWith(
          playing: false,
          processingState: engaged
              ? AudioProcessingState.ready
              : AudioProcessingState.idle,
        ),
      );
    }
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) {
    // Read the player after any earlier headset event has finished, rather
    // than toggling against the notification's optimistic playback state.
    final task = _buttonCommands.then(
      (_) => switch (button) {
        MediaButton.media =>
          studio.playing || studio.switchingTrack ? pause() : play(),
        MediaButton.next => skipToNext(),
        MediaButton.previous => skipToPrevious(),
      },
    );
    _buttonCommands = task.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return task;
  }

  @override
  Future<void> seek(Duration position) {
    ++_request;
    return studio.seek(position);
  }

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
