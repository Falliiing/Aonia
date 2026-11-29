import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'netease_endpoint.dart';
import 'src/wire.dart';

class OfflineCatalog {
  OfflineCatalog(this.directory);
  final Directory directory;
  static const _endpoints = {
    NeteaseEndpoint.search,
    NeteaseEndpoint.cloudsearch,
    NeteaseEndpoint.lyric,
    NeteaseEndpoint.lyricNew,
    NeteaseEndpoint.songDetail,
    NeteaseEndpoint.playlistDetail,
    NeteaseEndpoint.playlistTrackAll,
    NeteaseEndpoint.toplist,
    NeteaseEndpoint.album,
  };
  static const _privateKeys = {
    'cookie',
    'set-cookie',
    'headers',
    'music_u',
    'music_a',
    '__csrf',
    'jsessionid-wyyy',
    'token',
    'accesstoken',
    'refreshtoken',
    'password',
    'authorization',
  };
  static const _schema = 1;
  final _random = Random.secure();

  bool accepts(NeteaseEndpoint endpoint, Json parameters) =>
      _endpoints.contains(endpoint) && !_private(parameters);

  static bool isCredential(String key) =>
      _privateKeys.contains(key.toLowerCase());

  bool _private(dynamic value) {
    if (value is List) return value.any(_private);
    if (value is String && value.startsWith('http')) {
      final uri = Uri.tryParse(value);
      if (uri != null &&
          (uri.userInfo.isNotEmpty ||
              uri.host.endsWith('.music.126.net') &&
                  RegExp(
                    r'\.(mp3|flac|m4a|aac|ogg|m3u8)$',
                    caseSensitive: false,
                  ).hasMatch(uri.path) ||
              uri.queryParameters.keys.any(
                (key) => {
                  'token',
                  'expires',
                  'signature',
                  'auth_key',
                }.contains(key.toLowerCase()),
              ))) {
        return true;
      }
    }
    if (value is! Map) return false;
    return value.entries.any(
      (entry) => isCredential(entry.key.toString()) || _private(entry.value),
    );
  }

  dynamic _sorted(dynamic value) {
    if (value is Map<String, dynamic>) {
      final keys = value.keys.toList()..sort();
      return {for (final key in keys) key: _sorted(value[key])};
    }
    if (value is List) return value.map(_sorted).toList();
    return value;
  }

  File _file(NeteaseEndpoint endpoint, Json parameters) {
    final key = sha256.convert(
      utf8.encode(jsonEncode([_schema, endpoint.module, _sorted(parameters)])),
    );
    return File.fromUri(directory.absolute.uri.resolve('$key.json'));
  }

  Future<Json?> read(NeteaseEndpoint endpoint, Json parameters) async {
    if (!accepts(endpoint, parameters)) return null;
    try {
      final record = jsonDecode(
        await _file(endpoint, parameters).readAsString(),
      );
      if (record is! Json ||
          record['schema'] != _schema ||
          record['module'] != endpoint.module ||
          record['body'] is! Json ||
          record['body']['code'] != 200 ||
          _private(record['body'])) {
        return null;
      }
      return {
        'status': 200,
        'body': record['body'],
        'cookie': <String>[],
        'fromCache': true,
        'cachedAt': record['cachedAt'],
      };
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<void> write(
    NeteaseEndpoint endpoint,
    Json parameters,
    Json response,
    DateTime now,
  ) async {
    final body = response['body'];
    if (!accepts(endpoint, parameters) ||
        response['status'] != 200 ||
        body is! Json ||
        body['code'] != 200 ||
        _private(body)) {
      return;
    }
    final target = _file(endpoint, parameters);
    final temporary = File('${target.path}.${_random.nextInt(1 << 31)}.tmp');
    try {
      await directory.create(recursive: true);
      await temporary.writeAsString(
        jsonEncode({
          'schema': _schema,
          'module': endpoint.module,
          'cachedAt': now.toUtc().toIso8601String(),
          'body': body,
        }),
        flush: true,
      );
      await temporary.rename(target.path);
    } on FileSystemException {
      // A full or read-only disk must not turn a successful online read into a failure.
    } finally {
      try {
        if (await temporary.exists()) await temporary.delete();
      } on FileSystemException {
        /* best effort */
      }
    }
  }
}
