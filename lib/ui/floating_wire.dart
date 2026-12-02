import 'dart:convert';

import '../studio/lyrics.dart';

typedef PlayerPacket = Map<String, dynamic>;

const _prefix = '@aonia/player/1 ';
String playerPacket(PlayerPacket message) => '$_prefix${jsonEncode(message)}';

Stream<PlayerPacket> playerPackets(Stream<List<int>> bytes) async* {
  final stream = bytes
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter());
  await for (final line in stream) {
    if (!line.startsWith(_prefix)) continue;
    try {
      final data = jsonDecode(line.substring(_prefix.length));
      if (data is PlayerPacket && data['type'] is String) yield data;
    } on FormatException {
      continue;
    }
  }
}

class FloatingState {
  const FloatingState({
    this.track = '',
    this.title = '',
    this.artist = '',
    this.art,
    this.path,
    this.lines = const [],
    this.active = -1,
    this.playing = false,
    this.previous = false,
    this.next = false,
    this.tint,
    this.finish,
    this.brightness,
    this.loaded = false,
    this.position = Duration.zero,
  });
  final String track, title, artist;
  final String? art, path, tint, finish, brightness;
  final List<LyricLine> lines;
  final int active;
  final Duration position;
  final bool playing, previous, next, loaded;

  FloatingState merge(PlayerPacket message) {
    final cursor = message['type'] == 'cursor';
    if (cursor && message['track'] != track ||
        !cursor && message['type'] != 'state') {
      return this;
    }
    final id = message['track'];
    if (id is! String) return this;
    final raw = message['lyrics'];
    final document = !cursor && raw is List
        ? [
            for (final entry in raw)
              if (entry case [final int? time, final String text])
                LyricLine(
                  time == null ? null : Duration(milliseconds: time),
                  text,
                ),
          ]
        : (id == track ? lines : const <LyricLine>[]);
    final index = message['active'];
    final activeLine = index is int && index >= 0 && index < document.length
        ? index
        : -1;
    final timestamp = message['position'];
    final nextPosition = timestamp is int && timestamp >= 0
        ? Duration(milliseconds: timestamp)
        : id == track
        ? position
        : Duration.zero;
    if (cursor && activeLine == active && nextPosition == position) return this;
    return FloatingState(
      track: id,
      lines: document,
      active: activeLine,
      position: nextPosition,
      title: cursor ? title : message['title'] as String? ?? '',
      artist: cursor ? artist : message['artist'] as String? ?? '',
      art: cursor ? art : message['art'] as String?,
      path: cursor ? path : message['path'] as String?,
      playing: cursor ? playing : message['playing'] == true,
      previous: cursor ? previous : message['previous'] == true,
      next: cursor ? next : message['next'] == true,
      tint: cursor ? tint : message['tint'] as String?,
      finish: cursor ? finish : message['finish'] as String?,
      brightness: cursor ? brightness : message['brightness'] as String?,
      loaded: cursor ? loaded : message['loaded'] == true,
    );
  }
}
