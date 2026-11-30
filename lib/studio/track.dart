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
  final uri = Uri.parse(url);
  if (!RegExp(r'^p\d+\.music\.126\.net$').hasMatch(uri.host)) {
    yield url;
    return;
  }
  for (final host in {
    if (uri.host == 'p1.music.126.net') 'p3.music.126.net',
    uri.host,
    'p3.music.126.net',
    'p4.music.126.net',
  }) {
    yield uri.replace(host: host).toString();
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

class ArtistCredit {
  const ArtistCredit(this.name, {this.artistId, this.userId, this.avatar});
  final String name;
  final String? artistId, userId, avatar;
  bool get linked => artistId != null || userId != null;
  static String? identifier(dynamic value) =>
      RegExp(r'^[1-9]\d{0,21}$').hasMatch('$value') ? '$value' : null;
  static ArtistCredit? parse(dynamic row) {
    if (row is! Map || row['name'] is! String) return null;
    final name = (row['name'] as String).trim();
    return name.isEmpty
        ? null
        : ArtistCredit(
            name,
            artistId: identifier(row['id']),
            userId: identifier(row['userId'] ?? row['accountId']),
            avatar: cloudImage([
              row['img1v1Url'],
              row['avatar'],
              row['picUrl'],
            ]),
          );
  }

  Map<String, dynamic> toRecord() => {
    'name': name,
    'id': ?artistId,
    'userId': ?userId,
    'img1v1Url': ?avatar,
  };
}

class StudioTrack {
  const StudioTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.credits = const [],
    this.album = '',
    this.duration = Duration.zero,

    this.art,
  });
  final String id, title, artist, album;
  final List<ArtistCredit> credits;
  final Duration duration;

  final String? art;

  String get credit => artist.isEmpty ? '未知艺术家' : artist;
  String get remoteId => id.substring('cloud:'.length);
  Map<String, dynamic> toRecord() => {
    'id': remoteId,
    'name': title,
    'dt': duration.inMilliseconds,
    'ar': credits.isEmpty
        ? [
            if (artist.isNotEmpty) {'name': artist},
          ]
        : credits.map((item) => item.toRecord()).toList(),
    'al': {'name': album, 'picUrl': ?officialImage(art)},
  };
  static StudioTrack? fromCloud(dynamic record) {
    if (record is! Map ||
        !RegExp(r'^\d+$').hasMatch('${record['id']}') ||
        record['name'] is! String ||
        (record['name'] as String).trim().isEmpty) {
      return null;
    }
    final artists = record['ar'] ?? record['artists'];
    final credits = artists is List
        ? artists
              .map(ArtistCredit.parse)
              .whereType<ArtistCredit>()
              .toList(growable: false)
        : const <ArtistCredit>[];
    final album = record['al'] ?? record['album'];
    final millis = int.tryParse('${record['dt'] ?? record['duration']}') ?? 0;
    return StudioTrack(
      id: 'cloud:${record['id']}',
      title: record['name'],
      artist: credits.map((item) => item.name).join(' / '),
      credits: credits,
      album: album is Map && album['name'] is String ? album['name'] : '',
      duration: Duration(milliseconds: millis < 0 ? 0 : millis),

      art: _albumArt(record, album),
    );
  }
}

String clockText(Duration value) =>
    '${value.inMinutes}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';
