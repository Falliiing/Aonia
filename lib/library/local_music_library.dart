import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'audio_tags.dart';

const _formats = {
  'mp3',
  'm4a',
  'aac',
  'flac',
  'wav',
  'ogg',
  'opus',
  'aif',
  'aiff',
  'wma',
};
final _digest = RegExp(r'^[a-f0-9]{64}$');

class LocalTrack {
  const LocalTrack._(
    this.digest,
    this.extension,
    this.title,
    this.artist,
    this.album,
    this.lyrics,
    this.durationMs,
    this.favorite,
    this._root,
    this._hasCover,
  );
  final Uri _root;
  final bool? _hasCover;
  Uri get _coverUri => _root.resolve('covers/$digest.art');
  Future<Uri?> artwork() async {
    if (_hasCover == false) return null;
    if (_hasCover == true && await File.fromUri(_coverUri).exists()) {
      return _coverUri;
    }
    return LocalMusicLibrary(Directory.fromUri(_root))._readLegacyCover(this);
  }

  final String digest, extension, title, artist, album, lyrics;
  final int durationMs;
  final bool favorite;
  String get id => 'local:$digest';

  Map<String, dynamic> toJson() => {
    'digest': digest,
    'extension': extension,
    'title': title,
    'artist': artist,
    'album': album,
    'lyrics': lyrics,
    'durationMs': durationMs,
    'favorite': favorite,
    'hasCover': ?_hasCover,
  };

  factory LocalTrack._read(dynamic value, Uri root) {
    if (value is! Map ||
        value['digest'] is! String ||
        !_digest.hasMatch(value['digest']) ||
        !_formats.contains(value['extension']) ||
        value['durationMs'] is! int ||
        value['durationMs'] < 0 ||
        value['favorite'] is! bool ||
        [
          'title',
          'artist',
          'album',
          'lyrics',
        ].any((key) => value[key] is! String)) {
      throw const FormatException('本机曲库索引损坏');
    }
    return LocalTrack._(
      value['digest'],
      value['extension'],
      value['title'],
      value['artist'],
      value['album'],
      value['lyrics'],
      value['durationMs'],
      value['favorite'],
      root,
      value['hasCover'] is bool ? value['hasCover'] : null,
    );
  }

  Map<String, dynamic> get song => {
    'id': id,
    'name': title,
    'ar': [
      {'name': artist},
    ],
    'al': {'name': album},
    'dt': durationMs,
    'local': true,
  };
}

class LocalMusicLibrary {
  LocalMusicLibrary(this.directory);
  final Directory directory;
  static const all = 'local:library', favorites = 'local:favorites';
  static final _pending = <String, Future<void>>{};
  static final _random = Random.secure();
  Uri get _root => directory.absolute.uri;
  File get _index => File.fromUri(_root.resolve('library.json'));
  Directory get _media => Directory.fromUri(_root.resolve('media/'));
  File _file(LocalTrack track) =>
      File.fromUri(_media.uri.resolve('${track.digest}.${track.extension}'));
  String _temporary() =>
      '.${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 32)}.tmp';

  Future<T> _serialized<T>(Future<T> Function() action) {
    final key = _root.toString();
    final task = (_pending[key] ?? Future<void>.value()).then((_) => action());
    final barrier = task.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _pending[key] = barrier;
    barrier.then((_) {
      if (identical(_pending[key], barrier)) _pending.remove(key);
    });
    return task;
  }

  Future<List<LocalTrack>> _read() async {
    if (!await _index.exists()) return [];
    final document = jsonDecode(await _index.readAsString());
    if (document is! Map ||
        document['schema'] != 1 ||
        document['tracks'] is! List) {
      throw const FormatException('不支持的本机曲库格式');
    }
    return (document['tracks'] as List)
        .map((item) => LocalTrack._read(item, _root))
        .toList();
  }

  Future<void> _save(List<LocalTrack> tracks) async {
    final stage = File.fromUri(_root.resolve(_temporary()));
    try {
      await stage.writeAsString(
        jsonEncode({
          'schema': 1,
          'tracks': tracks.map((track) => track.toJson()).toList(),
        }),
        flush: true,
      );
      await stage.rename(_index.path);
    } finally {
      if (await stage.exists()) await stage.delete();
    }
  }

  Future<LocalTrack> importFile(
    File source, {
    String? title,
    String artist = '',
    String album = '',
    String lyrics = '',
    Duration duration = Duration.zero,
  }) => importAudio(
    source.uri.pathSegments.last,
    source.openRead,
    title: title,
    artist: artist,
    album: album,
    lyrics: lyrics,
    duration: duration,
  );

  Future<LocalTrack> importAudio(
    String name,
    Stream<List<int>> Function() openRead, {
    String? title,
    String artist = '',
    String album = '',
    String lyrics = '',
    Duration duration = Duration.zero,
  }) => _serialized(() async {
    final dot = name.lastIndexOf('.');
    final extension = dot > 0 ? name.substring(dot + 1).toLowerCase() : '';
    if (!_formats.contains(extension) || duration.isNegative) {
      throw const FormatException('不支持的音频格式或时长');
    }
    final tracks = await _read();
    await _media.create(recursive: true);
    final stage = File.fromUri(_media.uri.resolve(_temporary()));
    try {
      await openRead().pipe(stage.openWrite());
      if (await stage.length() == 0) throw const FormatException('音频文件为空');
      final hash = (await sha256.bind(stage.openRead()).single).toString();
      final existing = tracks
          .where((track) => track.digest == hash)
          .firstOrNull;
      final tags = existing == null
          ? await tagsFromFile(stage, withCover: true)
          : emptyTags;
      final track =
          existing ??
          LocalTrack._(
            hash,
            extension,
            title?.trim().isNotEmpty == true
                ? title!.trim()
                : tags.title.isEmpty
                ? name.substring(0, dot)
                : tags.title,
            artist.trim().isEmpty ? tags.artist : artist.trim(),
            album.trim().isEmpty ? tags.album : album.trim(),
            lyrics.isEmpty ? tags.lyrics : lyrics,
            (duration == Duration.zero ? tags.duration : duration)
                .inMilliseconds,
            false,
            _root,
            tags.cover != null,
          );
      final destination = _file(track);
      if (!await destination.exists()) await stage.rename(destination.path);
      if (existing == null) {
        if (tags.cover != null) await _writeCover(track, tags.cover!);
        await _save([...tracks, track]);
      }
      return track;
    } finally {
      if (await stage.exists()) await stage.delete();
    }
  });

  Future<List<LocalTrack>> tracks({
    String search = '',
    bool favoritesOnly = false,
  }) => _serialized(() async {
    final term = search.trim().toLowerCase();
    return (await _read())
        .where(
          (track) =>
              (!favoritesOnly || track.favorite) &&
              [
                track.title,
                track.artist,
                track.album,
              ].any((text) => text.toLowerCase().contains(term)),
        )
        .toList(growable: false);
  });

  Future<bool> setFavorite(String id, bool value) => _serialized(() async {
    final tracks = await _read();
    final index = tracks.indexWhere((track) => track.id == id);
    if (index < 0) return false;
    final old = tracks[index];
    if (old.favorite != value) {
      tracks[index] = LocalTrack._read({
        ...old.toJson(),
        'favorite': value,
      }, _root);
      await _save(tracks);
    }
    return true;
  });

  Future<Uri?> audioUri(LocalTrack track) async {
    final file = _file(track);
    return await file.exists() ? file.absolute.uri : null;
  }

  Future<void> _writeCover(LocalTrack track, List<int> bytes) async {
    final output = File.fromUri(track._coverUri);
    await output.parent.create(recursive: true);
    final stage = File.fromUri(output.parent.uri.resolve(_temporary()));
    try {
      await stage.writeAsBytes(bytes, flush: true);
      await stage.rename(output.path);
    } finally {
      if (await stage.exists()) await stage.delete();
    }
  }

  Future<Uri?> _readLegacyCover(LocalTrack track) => _serialized(() async {
    final tracks = await _read();
    final index = tracks.indexWhere((item) => item.id == track.id);
    if (index < 0) return null;
    final current = tracks[index];
    if (current._hasCover == false) return null;
    if (current._hasCover == true &&
        await File.fromUri(current._coverUri).exists()) {
      return current._coverUri;
    }
    final media = _file(current);
    if (!await media.exists()) return null;
    final bytes = (await tagsFromFile(media, withCover: true)).cover;
    if (bytes != null) await _writeCover(current, bytes);
    tracks[index] = LocalTrack._read({
      ...current.toJson(),
      'hasCover': bytes != null,
    }, _root);
    await _save(tracks);
    return bytes == null ? null : current._coverUri;
  });
}
