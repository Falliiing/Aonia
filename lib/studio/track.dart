import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../library/local_music_library.dart';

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
  for (final item in [
    if (album is Map) album['picUrl'],
    if (album is Map) album['blurPicUrl'],
    record['picUrl'],
    record['coverUrl'],
    record['coverImgUrl'],
  ]) {
    final url = officialImage(item);
    if (url != null) return url;
  }
  if (album is! Map) return null;
  final number =
      '${album['pic_str'] ?? album['picId_str'] ?? album['pic'] ?? album['picId']}';
  if (!RegExp(r'^[1-9]\d{0,22}$').hasMatch(number)) return null;
  const salt = '3go8&\$8*3*3h0k(2)2';
  final hash = base64Url.encode(
    md5.convert([
      for (var index = 0; index < number.length; index++)
        number.codeUnitAt(index) ^ salt.codeUnitAt(index % salt.length),
    ]).bytes,
  );
  return 'https://p3.music.126.net/$hash/$number.jpg';
}

enum TrackOrigin { session, local, cloud }

class StudioTrack {
  const StudioTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.origin,
    this.album = '',
    this.duration = Duration.zero,
    this.local,
    this.art,
    this.english = '',
  });
  final String id, title, artist, album, english;
  final Duration duration;
  final TrackOrigin origin;
  final LocalTrack? local;
  final String? art;

  String get credit => artist.isEmpty ? '未知艺术家' : artist;
  String get remoteId => id.substring('cloud:'.length);
  bool matches(String input) {
    final term = input.trim().toLowerCase();
    return [
      title,
      artist,
      album,
      english,
    ].any((part) => part.toLowerCase().contains(term));
  }

  factory StudioTrack.fromLocal(LocalTrack track) => StudioTrack(
    id: track.id,
    title: track.title,
    artist: track.artist,
    album: track.album,
    duration: Duration(milliseconds: track.durationMs),
    origin: TrackOrigin.local,
    local: track,
  );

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
      origin: TrackOrigin.cloud,
      art: _albumArt(record, album),
    );
  }

  Map<String, dynamic> toBookmark() => origin == TrackOrigin.session
      ? {'session': id}
      : {
          'id': remoteId,
          'name': title,
          'ar': [
            {'name': artist},
          ],
          'al': {'name': album, 'picUrl': ?art},
          'dt': duration.inMilliseconds,
        };
  static StudioTrack? fromBookmark(dynamic data) =>
      data is Map && data.containsKey('session')
      ? sessions.where((track) => track.id == data['session']).firstOrNull
      : fromCloud(data);
}

const sessions = [
  StudioTrack(
    id: 'session:tidal',
    title: '潮汐之间',
    english: 'Tidal Forms',
    artist: 'Aonia Studio',
    album: '地表来信',
    duration: Duration(seconds: 29),
    origin: TrackOrigin.session,
    art: 'assets/art/tidal.jpg',
  ),
  StudioTrack(
    id: 'session:dunes',
    title: '沙丘漫步',
    english: 'Dune Drift',
    artist: 'Aonia Studio',
    album: '地表来信',
    duration: Duration(seconds: 25),
    origin: TrackOrigin.session,
    art: 'assets/art/dunes.jpg',
  ),
  StudioTrack(
    id: 'session:clouds',
    title: '云层以外',
    english: 'Above the Clouds',
    artist: 'Aonia Studio',
    album: '地表来信',
    duration: Duration(seconds: 32),
    origin: TrackOrigin.session,
    art: 'assets/art/clouds.jpg',
  ),
];

String clockText(Duration value) =>
    '${value.inMinutes}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';
