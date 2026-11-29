import 'dart:convert';

import 'package:crypto/crypto.dart';

String? officialImage(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  final raw = value.trim();
  final uri = Uri.tryParse(raw.startsWith('//') ? 'https:$raw' : raw);
  if (uri == null ||
      !{'http', 'https'}.contains(uri.scheme) ||
      uri.userInfo.isNotEmpty ||
      uri.hasPort && uri.port != 443 && uri.port != 80 ||
      !const [
        'music.126.net',
        'music.163.com',
        'music.127.net',
      ].any((host) => uri.host == host || uri.host.endsWith('.$host'))) {
    return null;
  }
  return uri.replace(scheme: 'https', port: 443).toString();
}

String? _albumArt(Map record, dynamic album) {
  return cloudImage(
    [
      if (album is Map) album['picUrl'],
      if (album is Map) album['blurPicUrl'],
      record['picUrl'],
      record['coverUrl'],
      record['coverImgUrl'],
    ],
    [
      if (album is Map) ...[
        album['pic_str'],
        album['picId_str'],
        album['pic'],
        album['picId'],
      ],
    ],
  );
}

const cloudImageHeaders = {'Referer': 'https://music.163.com/'};

Iterable<String> cloudImageCandidates(String? source) sync* {
  final url = officialImage(source);
  if (url == null) return;
  yield url;
  final uri = Uri.parse(url);
  if (!RegExp(r'^p\d+\.music\.126\.net$').hasMatch(uri.host)) return;
  for (final host in ['p3.music.126.net', 'p4.music.126.net']) {
    if (host != uri.host) yield uri.replace(host: host).toString();
  }
}

String? cloudThumbnail(String? source, int pixels) {
  final url = officialImage(source);
  if (url == null) return null;
  final uri = Uri.parse(url);
  final size = pixels.clamp(48, 1200);
  return uri
      .replace(
        queryParameters: {...uri.queryParameters, 'param': '${size}y$size'},
      )
      .toString();
}

String? cloudImage(List<dynamic> urls, [List<dynamic> ids = const []]) {
  for (final item in urls) {
    final url = officialImage(item);
    if (url != null) return url;
  }
  final number = ids
      .map((id) => '$id')
      .where(RegExp(r'^[1-9]\d{0,22}$').hasMatch)
      .firstOrNull;
  if (number == null) return null;
  const salt = '3go8&\$8*3*3h0k(2)2';
  final hash = base64Url.encode(
    md5.convert([
      for (var index = 0; index < number.length; index++)
        number.codeUnitAt(index) ^ salt.codeUnitAt(index % salt.length),
    ]).bytes,
  );
  return 'https://p3.music.126.net/$hash/$number.jpg';
}

class StudioTrack {
  const StudioTrack({
    required this.id,
    required this.title,
    required this.artist,

    this.album = '',
    this.duration = Duration.zero,

    this.art,
  });
  final String id, title, artist, album;
  final Duration duration;

  final String? art;

  String get credit => artist.isEmpty ? '未知艺术家' : artist;
  String get remoteId => id.substring('cloud:'.length);
  static StudioTrack? fromCloud(dynamic record) {
    if (record is! Map ||
        !RegExp(r'^\d+$').hasMatch('${record['id']}') ||
        record['name'] is! String ||
        (record['name'] as String).trim().isEmpty) {
      return null;
    }
    final artists = record['ar'] ?? record['artists'];
    final album = record['al'] ?? record['album'];
    final millis = int.tryParse('${record['dt'] ?? record['duration']}') ?? 0;
    return StudioTrack(
      id: 'cloud:${record['id']}',
      title: record['name'],
      artist: artists is List
          ? artists
                .whereType<Map>()
                .map((artist) => artist['name'])
                .whereType<String>()
                .join(' / ')
          : '',
      album: album is Map && album['name'] is String ? album['name'] : '',
      duration: Duration(milliseconds: millis < 0 ? 0 : millis),

      art: _albumArt(record, album),
    );
  }
}

String clockText(Duration value) =>
    '${value.inMinutes}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';
