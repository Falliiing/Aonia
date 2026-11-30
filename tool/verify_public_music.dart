import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/studio/album_art_cache.dart';
import 'package:aonia/studio/track.dart';
import 'package:image/image.dart' as image;

Future<void> main() async {
  final root = await Directory.systemTemp.createTemp('aonia-public-');
  final service = NeteaseMusic(offline: false);
  final art = AlbumArtCache(root);
  final social = SocialApi(service.call);
  Future<void> check(String name, Future<bool> Function() action) async {
    try {
      if (await action()) {
        stdout.writeln('$name: OK');
        return;
      }
    } catch (_) {}
    stdout.writeln('$name: unavailable');
    exitCode = 1;
  }

  try {
    await check('charts and podcast episodes', () async {
      final stations = await social.podcastStations();
      if (stations.items.isEmpty || (await social.charts()).items.isEmpty) {
        return false;
      }
      for (final station in stations.items.take(3)) {
        if ((await social.episodes(station, 0)).items.isNotEmpty) return true;
      }
      return false;
    });
    await check('public recommendations and playlist thumbnail', () async {
      final playlists = await social.recommendations();
      final songs = await social.recommendedSongs(daily: false);
      final list = playlists.items
          .where((item) => item.cover != null)
          .firstOrNull;
      if (list == null || songs.isEmpty) return false;
      final thumbnail = await art.resolve(
        'playlist:${list.id}',
        list.cover,
        download: true,
      );
      return thumbnail != null &&
          image.decodeImage(await File.fromUri(thumbnail).readAsBytes()) !=
              null;
    });
    final song = StudioTrack.fromCloud(
      ((await service.call(NeteaseEndpoint.songDetail, {
                'ids': '186016',
              }))['body']?['songs']
              as List?)
          ?.firstOrNull,
    );
    await check('official album image decodes', () async {
      if (song == null) return false;
      final file = await art.resolve(song.id, song.art, download: true);
      return file != null &&
          image.decodeImage(await File.fromUri(file).readAsBytes()) != null;
    });
    await check(
      'artist ID resolves to musician page and public top songs',
      () async {
        final id = song?.credits.firstOrNull?.artistId;
        if (id == null) return false;
        final detail = await service.call(NeteaseEndpoint.artistDetail, {
          'id': id,
        });
        final top = await service.call(NeteaseEndpoint.artistTopSong, {
          'id': id,
        });
        return '${detail['body']?['data']?['artist']?['id']}' == id &&
            (top['body']?['songs'] as List?)?.isNotEmpty == true;
      },
    );
    for (final recent in [false, true]) {
      await check(
        recent ? 'recent comments' : 'hot comments',
        () async =>
            (await social.comments('186016', newest: recent)).items.isNotEmpty,
      );
    }
    await check('public search and profile', () async {
      final user = (await social.findUsers('网易云音乐', 0)).items.firstOrNull;
      return user != null && (await social.profile(user.id)).id == user.id;
    });
  } finally {
    art.close();
    service.close();
    await root.delete(recursive: true);
  }
}
