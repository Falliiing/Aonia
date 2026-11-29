import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../api/netease.dart';
import '../features/service.dart';
import '../features/social.dart';
import '../library/local_player.dart';
import '../library/native_audio.dart';
import 'album_art_cache.dart';
import 'track.dart';

typedef CollectionSnapshot = ({
  List<StudioTrack> tracks,
  List<StudioTrack> favorites,
});

abstract interface class StudioBackend {
  AudioOutput get output;
  Future<CollectionSnapshot> collection();
  Future<int> importAudio();
  Future<void> favorite(StudioTrack track, bool liked, {bool online = false});
  Future<List<StudioTrack>> cloudFavorites();
  Future<void> play(StudioTrack track);
  Future<List<StudioTrack>> searchCloud(String term);
  Future<String> lyrics(StudioTrack track);
  Future<Uri?> artwork(StudioTrack track, {bool online = false});
  Future<Json> runFeature(
    NeteaseEndpoint endpoint,
    Json parameters, {
    String? verification,
  });
  Future<void> close();
}

class NativeStudio implements StudioBackend {
  NativeStudio(this.player, {this.bundle, this.online, AlbumArtCache? albumArt})
    : _art = albumArt ?? AlbumArtCache(player.library.directory);
  final LocalPlayer player;
  final AssetBundle? bundle;
  final NeteaseMusic Function()? online;
  final AlbumArtCache _art;
  final _verificationKey = Object();
  NeteaseMusic? _service;
  NeteaseMusic? _deviceService;
  NeteaseMusic get _cloud => _service ??=
      online?.call() ??
      NeteaseMusic.local(
        player.library.directory,
        offline: false,
        verification: (_) async => Zone.current[_verificationKey] as String?,
      );
  @override
  Future<Json> runFeature(
    NeteaseEndpoint endpoint,
    Json parameters, {
    String? verification,
  }) {
    if (const {
      NeteaseEndpoint.innerVersion,
      NeteaseEndpoint.loginQrCreate,
      NeteaseEndpoint.eapiDecrypt,
      NeteaseEndpoint.decrypt,
    }.contains(endpoint)) {
      return (_deviceService ??= NeteaseMusic.local(
        player.library.directory,
      )).call(endpoint, parameters);
    }
    return runZoned(
      () => _cloud.call(endpoint, parameters),
      zoneValues: {_verificationKey: verification},
    );
  }

  @override
  AudioOutput get output => player.output;

  @override
  Future<CollectionSnapshot> collection() async {
    final local = (await player.library.tracks()).reversed
        .map(StudioTrack.fromLocal)
        .toList();
    return (
      tracks: local,
      favorites: [
        ...local.where((track) => track.local!.favorite),
        ...await _bookmarked(),
      ],
    );
  }

  Uri get _root => player.library.directory.absolute.uri;
  File get _bookmarks => File.fromUri(_root.resolve('bookmarks-v1.json'));

  Future<List<StudioTrack>> _bookmarked() async {
    if (!await _bookmarks.exists()) return [];
    final records = jsonDecode(await _bookmarks.readAsString());
    if (records is! List) throw const FormatException('收藏索引无法读取');
    return records
        .map(StudioTrack.fromBookmark)
        .whereType<StudioTrack>()
        .toList();
  }

  @override
  Future<int> importAudio() async {
    final known = (await player.library.tracks())
        .map((track) => track.id)
        .toSet();
    final picked = await player.importSelection();
    return picked.where((track) => known.add(track.id)).length;
  }

  @override
  Future<void> favorite(
    StudioTrack track,
    bool liked, {
    bool online = false,
  }) async {
    if (track.origin == TrackOrigin.local) {
      if (!await player.library.setFavorite(track.id, liked)) {
        throw const FileSystemException('本地曲目不存在');
      }
      return;
    }
    if (track.origin == TrackOrigin.cloud && online) {
      final api = SocialApi(_cloud.call);
      final user = await api.me();
      if (user == null) throw const StudioError('请先登录网易云');
      try {
        await api.setLiked(user.id, track.remoteId, liked);
      } on FeatureFailure catch (error) {
        throw StudioError(error.message);
      }
      return;
    }
    final entries = await _bookmarked();
    entries.removeWhere((item) => item.id == track.id);
    if (liked) entries.insert(0, track);
    await _bookmarks.parent.create(recursive: true);
    final stage = File(
      '${_bookmarks.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await stage.writeAsString(
        jsonEncode(entries.map((item) => item.toBookmark()).toList()),
        flush: true,
      );
      await stage.rename(_bookmarks.path);
    } finally {
      if (await stage.exists()) await stage.delete();
    }
  }

  @override
  Future<List<StudioTrack>> cloudFavorites() async {
    try {
      final api = SocialApi(_cloud.call);
      final user = await api.me();
      return user == null ? [] : await api.likedTracks(user.id);
    } on FeatureFailure catch (error) {
      throw StudioError(error.message);
    }
  }

  @override
  Future<void> play(StudioTrack track) async {
    switch (track.origin) {
      case TrackOrigin.local:
        await player.play(track.local!);
      case TrackOrigin.session:
        final session = sessions.firstWhere((item) => item.id == track.id);
        final slug = session.id.substring('session:'.length);
        final file = File.fromUri(_root.resolve('sessions-v1/$slug.wav'));
        if (!await file.exists()) {
          final data = await (bundle ?? rootBundle).load(
            'assets/audio/$slug.wav',
          );
          await file.parent.create(recursive: true);
          final stage = File('${file.path}.tmp');
          try {
            await stage.writeAsBytes(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
              flush: true,
            );
            await stage.rename(file.path);
          } finally {
            if (await stage.exists()) await stage.delete();
          }
        }
        await output.playFile(file);
      case TrackOrigin.cloud:
        final body = _body(await _cloud.playbackUrl(track.remoteId));
        final entries = body['data'];
        final entry = entries is List && entries.isNotEmpty
            ? entries.first
            : null;
        final raw =
            entry is Map && (entry['code'] == null || entry['code'] == 200)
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
        final stream = output;
        if (stream is! NetworkAudioOutput) {
          throw const StudioError('当前设备不支持在线播放');
        }
        await (stream as NetworkAudioOutput).playUrl(uri);
    }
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
    if (track.origin != TrackOrigin.cloud) return track.local?.lyrics ?? '';
    final lrc = _body(await _cloud.lyrics(track.remoteId))['lrc'];
    return lrc is Map && lrc['lyric'] is String ? lrc['lyric'] : '';
  }

  @override
  Future<Uri?> artwork(StudioTrack track, {bool online = false}) async {
    if (track.origin != TrackOrigin.cloud) return track.local?.artwork();
    return _art.resolve(
      track.id,
      track.art,
      download: online,
      missingUrl: () async {
        final records = _body(
          await _cloud.call(NeteaseEndpoint.songDetail, {
            'ids': track.remoteId,
          }),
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
  }

  @override
  Future<void> close() async {
    _art.close();
    _service?.close();
    _deviceService?.close();
    await player.close();
  }
}

class StudioError implements Exception {
  const StudioError(this.message);
  final String message;
}

Future<StudioBackend> openStudio() async =>
    NativeStudio(await openLocalPlayer());
