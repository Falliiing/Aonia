import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../api/netease.dart';
import '../features/service.dart';
import 'storage.dart';
import 'track.dart';

class MediaCache {
  MediaCache(
    Directory directory,
    FeatureCall call, {
    String Function()? scope,
    http.Client? client,
  }) : this._(directory, call, scope ?? _publicScope, client);

  MediaCache._(Directory directory, this.call, this._scope, this._client)
    : _audio = Directory.fromUri(
        directory.absolute.uri.resolve('audio-cache/'),
      ),
      _preference = AtomicStore(
        File.fromUri(directory.absolute.uri.resolve('cache-limit.txt')),
      );

  final FeatureCall call;
  final String Function() _scope;
  final Directory _audio;
  final AtomicStore _preference;
  http.Client? _client;
  static const mib = 1024 * 1024;
  static const limits = [
    128 * mib,
    256 * mib,
    512 * mib,
    1024 * mib,
    2048 * mib,
  ];
  static const defaultLimit = 512 * mib, maximumFile = 128 * mib;
  static const _formats = {'mp3', 'flac', 'm4a', 'aac', 'wav', 'ogg', 'mp4'};
  static final _filename = RegExp(
    r'^[0-9a-f]{64}\.(mp3|flac|m4a|aac|wav|ogg|mp4)$',
  );
  final _downloads = <String, Future<File>>{};
  Future<void> _mutations = Future.value();
  int _limit = defaultLimit, _generation = 0;
  bool _closed = false;
  int get limit => _limit;

  static String _publicScope() => '';
  String _key(String scope, StudioTrack track, String level) => sha256
      .convert(utf8.encode(jsonEncode([scope, track.remoteId, level])))
      .toString();

  Future<File?> cached(StudioTrack track, String level) async {
    if (_closed) return null;
    final generation = _generation, scope = _scope();
    await _mutations;
    final file = await _find(_key(scope, track, level));
    return generation == _generation && scope == _scope() ? file : null;
  }

  Future<File?> _find(String key) async {
    for (final format in _formats) {
      final file = File.fromUri(_audio.uri.resolve('$key.$format'));
      try {
        if (await file.length() == 0) continue;
      } on FileSystemException {
        continue;
      }
      try {
        await file.setLastModified(DateTime.now());
      } on FileSystemException {
        // A Windows decoder can still hold the file open.
      }
      return file;
    }
    return null;
  }

  Future<File> store(StudioTrack track, String level) {
    if (_closed) return Future.error(const FeatureFailure('歌曲缓存不可用'));
    final scope = _scope(), generation = _generation;
    final key = _key(scope, track, level), operation = '$generation:$key';
    return _downloads.putIfAbsent(
      operation,
      () => _download(
        track,
        level,
        key,
        () => !_closed && generation == _generation && scope == _scope(),
      ).whenComplete(() {
        _downloads.remove(operation);
      }),
    );
  }

  Future<File> _download(
    StudioTrack track,
    String level,
    String key,
    bool Function() active,
  ) async {
    void check() {
      if (!active()) throw const FeatureFailure('歌曲缓存已取消');
    }

    await _mutations;
    check();
    final existing = await _find(key);
    check();
    if (existing != null) return existing;
    final reply = FeatureReply(
      await call(NeteaseEndpoint.songDownloadUrlV1, {
        'id': track.remoteId,
        'level': level,
      }),
    )..requireSuccess();
    final item = reply.data is List
        ? (reply.data as List).firstOrNull
        : reply.data;
    final url =
        item is Map &&
            int.tryParse('${item['code']}') == 200 &&
            item['level'] == level &&
            item['freeTrialInfo'] == null &&
            (item['id'] == null || '${item['id']}' == track.remoteId)
        ? officialImage(item['url'])
        : null;
    if (url == null || item is! Map) {
      throw const FeatureFailure('当前账号未获得此音质的完整下载授权');
    }
    final expected = int.tryParse('${item['size']}');
    if (expected != null && (expected <= 0 || expected > maximumFile)) {
      throw const FeatureFailure('歌曲超出可缓存大小');
    }
    final uri = Uri.parse(url);
    final fromUrl = uri.pathSegments.lastOrNull?.split('.').last.toLowerCase();
    final format = '${item['type'] ?? fromUrl}'.toLowerCase();
    if (!_formats.contains(format)) throw const FeatureFailure('不支持缓存此音频格式');
    check();
    await _audio.create(recursive: true);
    final target = File.fromUri(_audio.uri.resolve('$key.$format'));
    final stage = File(
      '${target.path}.${DateTime.now().microsecondsSinceEpoch}.part',
    );
    const timeout = Duration(seconds: 20);
    final abort = Completer<void>();
    try {
      final request = http.AbortableRequest(
        'GET',
        uri,
        abortTrigger: abort.future,
      )..followRedirects = false;
      final response = await (_client ??= http.Client())
          .send(request)
          .timeout(timeout);
      var length = 0;
      final stream = StreamIterator(response.stream.timeout(timeout));
      try {
        if (response.statusCode != HttpStatus.ok ||
            (response.contentLength ?? 0) > maximumFile ||
            (response.headers['content-type'] ?? '').startsWith('text/')) {
          throw const FeatureFailure('歌曲缓存下载失败，请重试');
        }
        final output = await stage.open(mode: FileMode.writeOnly);
        try {
          while (await stream.moveNext()) {
            check();
            length += stream.current.length;
            if (length > maximumFile) throw const FeatureFailure('歌曲超出可缓存大小');
            await output.writeFrom(stream.current);
          }
        } finally {
          await output.close();
        }
      } finally {
        await stream.cancel();
      }
      if (length == 0 ||
          (expected ?? response.contentLength ?? length) != length) {
        throw const FeatureFailure('未收到完整歌曲数据');
      }
      return await _mutate(() async {
        check();
        if (!await _prune(incoming: length)) {
          throw const FeatureFailure('缓存空间不足，请增加上限或停止播放后重试');
        }
        check();
        return stage.rename(target.path);
      });
    } on TimeoutException {
      throw const FeatureFailure('歌曲缓存超时，请重试');
    } finally {
      abort.complete();
      try {
        if (await stage.exists()) await stage.delete();
      } on FileSystemException {
        // An abandoned partial will never be selected for playback.
      }
    }
  }

  Future<T> _mutate<T>(Future<T> Function() work) {
    final task = _mutations.then((_) => work());
    _mutations = task.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return task;
  }

  Stream<File> _files() async* {
    if (!await _audio.exists()) return;
    await for (final item in _audio.list(followLinks: false)) {
      if (item is File && _filename.hasMatch(item.uri.pathSegments.last)) {
        yield item;
      }
    }
  }

  Future<int> size() async {
    var total = 0;
    await for (final file in _files()) {
      total += (await file.stat()).size;
    }
    return total;
  }

  Future<void> setLimit(int bytes) => _mutate(() async {
    if (!limits.contains(bytes)) throw ArgumentError.value(bytes, 'bytes');
    await _preference.write(utf8.encode('$bytes'));
    _limit = bytes;
    await _prune();
  });

  Future<void> restoreLimit() async {
    try {
      final value = int.tryParse(await _preference.file.readAsString());
      if (limits.contains(value)) _limit = value!;
    } on FileSystemException {
      // First launch or a deleted preference uses the default limit.
    }
    // Only the main application owns this directory. Remove stages left by a crash.
    if (!await _audio.exists()) return;
    await for (final file in _audio.list(followLinks: false)) {
      if (file is File && file.path.endsWith('.part')) await _delete(file);
    }
  }

  Future<bool> _prune({int incoming = 0}) async {
    final dated = <(File, FileStat)>[
      await for (final file in _files()) (file, await file.stat()),
    ];
    dated.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    var total = dated.fold<int>(incoming, (sum, entry) => sum + entry.$2.size);
    for (final (file, stat) in dated) {
      if (total <= _limit) break;
      if (await _delete(file)) total -= stat.size;
    }
    return total <= _limit;
  }

  Future<bool> _delete(File file) async {
    try {
      await file.delete();
      return true;
    } on FileSystemException {
      return !await file.exists();
    }
  }

  Future<void> clear() {
    ++_generation;
    return _mutate(() async {
      var complete = true;
      await for (final file in _files()) {
        if (!await _delete(file)) complete = false;
      }
      if (!complete) throw const FeatureFailure('部分歌曲正在使用，请切换歌曲或退出播放后重试');
    });
  }

  void close() {
    _closed = true;
    ++_generation;
    _client?.close();
  }
}
