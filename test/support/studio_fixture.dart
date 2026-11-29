import 'dart:async';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/track.dart';

class TestAudio implements AudioOutput {
  final phases = StreamController<PlaybackPhase>.broadcast(sync: true);
  final positions = StreamController<Duration>.broadcast(sync: true);
  final durations = StreamController<Duration>.broadcast(sync: true);
  final calls = <String>[];
  @override
  Stream<PlaybackPhase> get phase => phases.stream;
  @override
  Stream<Duration> get position => positions.stream;
  @override
  Stream<Duration> get duration => durations.stream;
  @override
  Future<void> playFile(File file) async {
    calls.add('file:${file.uri.pathSegments.last}');
    phases.add(PlaybackPhase.playing);
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    phases.add(PlaybackPhase.paused);
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
    phases.add(PlaybackPhase.playing);
  }

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek:${position.inMilliseconds}');
    positions.add(position);
  }

  @override
  Future<void> close() async {
    await Future.wait([phases.close(), positions.close(), durations.close()]);
  }
}

class TestStudio implements StudioBackend {
  @override
  final TestAudio output = TestAudio();
  List<StudioTrack> local = [], saved = [], imports = [];
  final played = <String>[], terms = <String>[];
  bool broken = false,
      denyPlayback = false,
      failImport = false,
      failSave = false;
  Future<List<StudioTrack>> Function(String)? remoteSearch;
  Future<String> Function(StudioTrack)? readLyrics;
  Future<Uri?> Function(StudioTrack, bool)? readArt;
  @override
  Future<Uri?> artwork(StudioTrack track, {bool online = false}) async =>
      readArt == null ? track.local?.artwork() : readArt!(track, online);
  Future<Json> Function(NeteaseEndpoint, Json)? featureCall;
  @override
  Future<Json> runFeature(
    NeteaseEndpoint endpoint,
    Json parameters, {
    String? verification,
  }) async => featureCall == null
      ? {
          'status': 503,
          'body': {'code': 503},
        }
      : await featureCall!(endpoint, parameters);
  @override
  Future<CollectionSnapshot> collection() async {
    if (broken) throw const FormatException();
    return (tracks: [...local], favorites: [...saved]);
  }

  @override
  Future<int> importAudio() async {
    if (failImport) throw StateError('import');
    local = [...imports, ...local];
    return imports.length;
  }

  @override
  Future<void> favorite(
    StudioTrack track,
    bool liked, {
    bool online = false,
  }) async {
    if (failSave) throw StateError('save');
    saved.removeWhere((item) => item.id == track.id);
    if (liked) saved.add(track);
  }

  @override
  Future<List<StudioTrack>> cloudFavorites() async =>
      saved.where((song) => song.origin == TrackOrigin.cloud).toList();

  @override
  Future<void> play(StudioTrack track) async {
    if (denyPlayback) throw const StudioError('这首歌暂无授权播放地址');
    played.add(track.id);
    output.phases.add(PlaybackPhase.playing);
  }

  @override
  Future<List<StudioTrack>> searchCloud(String term) async {
    terms.add(term);
    return remoteSearch == null ? [] : await remoteSearch!(term);
  }

  @override
  Future<String> lyrics(StudioTrack track) async => readLyrics != null
      ? readLyrics!(track)
      : track.origin == TrackOrigin.session
      ? ''
      : '[00:00.00]海岸';
  @override
  Future<void> close() => output.close();
}
