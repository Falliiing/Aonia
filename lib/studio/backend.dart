import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../api/netease.dart';
import '../features/service.dart';
import '../features/social.dart';
import '../library/local_player.dart';
import '../library/native_audio.dart';
import 'album_art_cache.dart';
import 'lyrics.dart';
import 'playback_memory.dart';
import 'storage.dart';
import 'track.dart';

abstract interface class StudioBackend {
  AudioOutput get output;
  Future<void> favorite(StudioTrack track, bool liked);
  Future<void> play(StudioTrack track);
  Future<List<StudioTrack>> searchCloud(String term);
  Future<String> lyrics(StudioTrack track);
  Future<Uri?> artwork(StudioTrack track, {bool online = true});
  Future<Json> runFeature(
    NeteaseEndpoint endpoint,
    Json parameters, {
    String? verification,
  });
  Future<void> close();
}

abstract interface class QualityPlayback {
  String get quality;
  set quality(String level);
  Future<void> playAtQuality(StudioTrack track, String level);
}

class NativeStudio implements StudioBackend, QualityPlayback {
  NativeStudio(
    Directory directory,
    this.output, {
    this.online,
    this.memory,
    AlbumArtCache? albumArt,
  }) : _art = albumArt ?? AlbumArtCache(directory);
  @override
  final AudioOutput output;
  final NeteaseMusic Function()? online;
  final PlaybackMemory? memory;
  void Function()? onSignedOut;
  final AlbumArtCache _art;
  final _verificationKey = Object();
  NeteaseMusic? _service;
  NeteaseMusic get _cloud => _service ??=
      online?.call() ??
      NeteaseMusic(
        offline: false,
        verification: (_) async => Zone.current[_verificationKey] as String?,
      );

  @override
  Future<Json> runFeature(
    NeteaseEndpoint endpoint,
    Json parameters, {
    String? verification,
  }) => runZoned(() async {
    final reply = await _cloud.call(endpoint, parameters);
    if (endpoint == NeteaseEndpoint.logout &&
        reply['body'] is Map &&
        reply['body']['code'] == 200) {
      onSignedOut?.call();
    }
    return reply;
  }, zoneValues: {_verificationKey: verification});

  @override
  Future<void> favorite(StudioTrack track, bool liked) async {
    final api = SocialApi(_cloud.call);
    try {
      final user = await api.me();
      if (user == null) throw const StudioError('请先登录网易云');
      await api.setLiked(user.id, track.remoteId, liked);
    } on FeatureFailure catch (error) {
      throw StudioError(error.message);
    }
  }

  @override
  String quality = 'standard';
  @override
  Future<void> play(StudioTrack track) => playAtQuality(track, quality);
  @override
  Future<void> playAtQuality(StudioTrack track, String level) async {
    final entries = _body(
      await _cloud.playbackUrl(track.remoteId, level: level),
    )['data'];
    final entry = entries is List ? entries.firstOrNull : null;
    final raw = entry is Map && (entry['code'] == null || entry['code'] == 200)
        ? entry['url']
        : null;
    var uri = raw is String ? Uri.tryParse(raw) : null;
    if (uri?.scheme == 'http') uri = uri!.replace(scheme: 'https');
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.userInfo.isNotEmpty ||
        !['music.126.net', 'music.163.com', 'music.127.net'].any(
          (domain) => uri!.host == domain || uri.host.endsWith('.$domain'),
        )) {
      throw const StudioError('这首歌暂无授权播放地址');
    }
    final speaker = output;
    if (speaker is! NetworkAudioOutput) throw const StudioError('当前设备不支持在线播放');
    await (speaker as NetworkAudioOutput).playUrl(uri);
  }

  Json _body(Json response) {
    final body = response['body'];
    if (response['status'] != 200 || body is! Json || body['code'] != 200) {
      throw const StudioError('网易云暂不可用，请稍后重试');
    }
    return body;
  }

  @override
  Future<List<StudioTrack>> searchCloud(String term) async {
    final result = _body(await _cloud.searchSongs(term))['result'];
    final records = result is Map ? result['songs'] : null;
    return records is List
        ? records.map(StudioTrack.fromCloud).whereType<StudioTrack>().toList()
        : [];
  }

  @override
  Future<String> lyrics(StudioTrack track) async {
    final reply = _body(await _cloud.lyrics(track.remoteId));
    String text(dynamic entry) => entry is Map && entry['lyric'] is String
        ? entry['lyric'] as String
        : '';
    final standard = text(reply['lrc']);
    if (parseLyrics(standard).firstOrNull?.time != null) return standard;
    final wordTimed = text(reply['yrc']);
    return parseLyrics(wordTimed).firstOrNull?.time != null
        ? wordTimed
        : standard;
  }

  @override
  Future<Uri?> artwork(StudioTrack track, {bool online = true}) => _art.resolve(
    track.id,
    track.art,
    download: online,
    missingUrl: () async {
      final records = _body(
        await _cloud.call(NeteaseEndpoint.songDetail, {'ids': track.remoteId}),
      )['songs'];
      return records is List
          ? records
                .map(StudioTrack.fromCloud)
                .whereType<StudioTrack>()
                .where((song) => song.id == track.id)
                .firstOrNull
                ?.art
          : null;
    },
  );

  @override
  Future<void> close() async {
    _art.close();
    _service?.close();
    await output.close();
  }
}

class StudioError implements Exception {
  const StudioError(this.message);
  final String message;
}

Future<NativeStudio> openStudio({Directory? storage}) async {
  final directory = storage ?? await getApplicationSupportDirectory();
  final studio = NativeStudio(
    directory,
    NativeAudioOutput(),
    memory: PlaybackMemory(directory),
  );
  try {
    if (Platform.isWindows || Platform.isAndroid) {
      await SessionVault(directory).attach(studio._cloud);
    }
    return studio;
  } catch (_) {
    await studio.close();
    rethrow;
  }
}
