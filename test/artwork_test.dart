import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/studio/album_art_cache.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/track.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/studio_fixture.dart';

final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/aV8AAAAASUVORK5CYII=',
);
const photo = 'https://p3.music.126.net/album.jpg';

void main() {
  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('aonia-art-test-'),
  );
  tearDown(() => root.delete(recursive: true));
  test('native artwork resolver hydrates only the requested legacy bookmark on an explicit online view', () async {
    var serviceCalls = 0, downloads = 0;
    final fixture = StudioTrack.fromCloud({'id': 17, 'name': '海风'})!;
    final studio = NativeStudio(
      LocalPlayer(LocalMusicLibrary(root), TestAudio(), () async => []),
      albumArt: AlbumArtCache(
        root,
        client: MockClient((request) async {
          expect(request.url.path, '/album.jpg');
          downloads++;
          return http.Response.bytes(pixel, 200);
        }),
      ),
      online: () => NeteaseMusic(
        offline: false,
        sender: (path, data, options) async {
          serviceCalls++;
          return {
            'status': 200,
            'body': {
              'code': 200,
              if (serviceCalls > 1)
                'songs': [
                  {
                    'id': 15,
                    'name': '别的歌',
                    'al': {'picUrl': 'https://p3.music.126.net/wrong.jpg'},
                  },
                  {
                    'id': 17,
                    'name': '海风',
                    'al': {'picUrl': photo},
                  },
                ],
            },
          };
        },
      ),
    );
    addTearDown(studio.close);
    await studio.favorite(fixture, true);
    final legacy = (await studio.collection()).favorites.single;
    expect(await studio.artwork(sessions.first), isNull);
    expect(await studio.artwork(legacy), isNull);
    expect(serviceCalls, 0);
    expect(await studio.artwork(legacy, online: true), isNull);
    final uri = await studio.artwork(legacy, online: true);
    expect(uri, isNotNull);
    expect(await File.fromUri(uri!).readAsBytes(), pixel);
    expect(await studio.artwork(legacy), uri);
    expect(serviceCalls, 2);
    expect(downloads, 1);
  });
  test('cloud sleeves normalize official URLs, derive from nonzero picture IDs and survive bookmarks', () {
    for (final url in [
      'http://p3.music.126.net/album.jpg',
      '//p3.music.126.net/album.jpg',
      photo,
    ]) {
      expect(officialImage(url), photo);
    }
    for (final url in [
      null,
      'data:image/png,foo',
      'https://music.126.net.bad/c',
      'https://user@p3.music.126.net/c',
      'https://p3.music.126.net:888/c',
    ]) {
      expect(officialImage(url), isNull);
    }
    StudioTrack from(Map fields) =>
        StudioTrack.fromCloud({'id': 17, 'name': '岛', ...fields})!;
    for (final fields in [
      {
        'al': {'picUrl': photo},
      },
      {
        'album': {'blurPicUrl': photo},
      },
      {'coverImgUrl': photo},
    ]) {
      expect(StudioTrack.fromBookmark(from(fields).toBookmark())!.art, photo);
    }
    final url = from({
      'al': {'picId_str': '1234567890123456789'},
    }).art;
    expect(
      url,
      matches(
        r'^https://p3\.music\.126\.net/[\w=-]+/1234567890123456789\.jpg$',
      ),
    );
    expect(
      from({
        'al': {'pic': 0},
      }).art,
      isNull,
    );
    expect(from({}).art, isNull);
  });
  test('only an online view can fetch cover data; requests coalesce and restarts reuse disk', () async {
    var calls = 0, hydrated = 0;
    final pending = Completer<http.Response>();
    final cache = AlbumArtCache(
      root,
      client: MockClient((request) async {
        calls++;
        expect(request.url.queryParameters['param'], '512y512');
        expect(request.followRedirects, isFalse);
        return pending.future;
      }),
    );
    final attempted = Completer<void>();
    Future<String?> hydrate() async {
      hydrated++;
      attempted.complete();
      return photo;
    }

    expect(await cache.resolve('cloud:17', null, missingUrl: hydrate), isNull);
    final first = cache.resolve(
      'cloud:17',
      null,
      download: true,
      missingUrl: hydrate,
    );
    final second = cache.resolve(
      'cloud:17',
      null,
      download: true,
      missingUrl: hydrate,
    );
    await attempted.future;
    pending.complete(http.Response.bytes(pixel, 200));
    final files = await Future.wait([first, second]);
    expect(hydrated, 1);
    expect(calls, 1);
    expect(files.first, files.last);
    expect(await File.fromUri(files.first!).readAsBytes(), pixel);
    cache.close();
    expect(await cache.resolve('cloud:17', photo), isNull);
    final offline = AlbumArtCache(
      root,
      client: MockClient((_) => throw StateError('offline')),
    );
    expect(await offline.resolve('cloud:17', null), files.first);
    offline.close();
  });
  test('untrusted or broken images, redirects and oversized downloads leave no cache entry', () async {
    var calls = 0;
    final store = AlbumArtCache(
      root,
      client: MockClient((_) async {
        calls++;
        return switch (calls) {
          1 => http.Response(
            '',
            302,
            headers: {'location': 'https://example.invalid'},
          ),
          2 => http.Response('<html>not a cover</html>', 200),
          3 => http.Response.bytes(List.filled(1024 * 1024 + 1, 0), 200),
          _ => throw http.ClientException('offline'),
        };
      }),
    );
    expect(
      await store.resolve('bad', 'https://example.invalid/a', download: true),
      isNull,
    );
    for (var attempt = 0; attempt < 4; attempt++) {
      expect(await store.resolve('bad', photo, download: true), isNull);
    }
    expect(calls, 4);
    expect(await root.list().isEmpty, isTrue);
    store.close();
  });
  test('retention prunes the oldest cached thumbnails without touching unrelated files', () async {
    final dir = await Directory.fromUri(root.uri.resolve('album-art/'))
        .create();
    for (var index = 0; index < 193; index++) {
      await File.fromUri(dir.uri.resolve('$index.art')).writeAsBytes(pixel);
    }
    final note = await File.fromUri(dir.uri.resolve('keep.txt'))
        .writeAsString('keep');
    final cache = AlbumArtCache(
      root,
      client: MockClient((_) async => http.Response.bytes(pixel, 200)),
    );
    expect(await cache.resolve('cloud:1', photo, download: true), isNotNull);
    expect(
      await dir.list().where((file) => file.path.endsWith('.art')).length,
      192,
    );
    expect(await note.exists(), isTrue);
    cache.close();
  });
  test('import extracts a front APIC, repairs old and missing covers, and preserves likes', () async {
    List<int> frame(String name, List<int> payload) => [
      ...ascii.encode(name),
      0,
      0,
      payload.length >> 8,
      payload.length & 255,
      0,
      0,
      ...payload,
    ];
    List<int> picture(int type, List<int> bytes) =>
        frame('APIC', [0, ...ascii.encode('image/png'), 0, type, 0, ...bytes]);
    final frames = [
      ...frame('TIT2', [0, ...ascii.encode('Tide')]),
      ...picture(4, [1, 2, 3]),
      ...picture(3, pixel),
    ];
    final audio = [
      ...ascii.encode('ID3'),
      3,
      0,
      0,
      0,
      0,
      frames.length >> 7,
      frames.length & 127,
      ...frames,
      0xff,
      0xfb,
      0x90,
      0,
      ...List.filled(413, 0),
    ];
    final library = LocalMusicLibrary(root);
    final track = await library.importAudio(
      'disc.mp3',
      () => Stream.value(audio),
    );
    expect(track.title, 'Tide');
    expect(track.toJson()['hasCover'], true);
    final cover = File.fromUri((await track.artwork())!);
    expect(await cover.readAsBytes(), pixel);
    await cover.delete();
    expect(await track.artwork(), cover.uri);
    expect(await cover.readAsBytes(), pixel);
    await library.setFavorite(track.id, true);
    final index = File.fromUri(root.uri.resolve('library.json'));
    final json = jsonDecode(await index.readAsString());
    (json['tracks'].single as Map).remove('hasCover');
    await index.writeAsString(jsonEncode(json));
    await cover.delete();
    final legacy = (await LocalMusicLibrary(root).tracks()).single;
    expect(await Future.wait([legacy.artwork(), legacy.artwork()]), [
      cover.uri,
      cover.uri,
    ]);
    expect(await cover.readAsBytes(), pixel);
    final restored = (await library.tracks(favoritesOnly: true)).single;
    expect(restored.toJson()['hasCover'], true);
    expect(restored.id, track.id);
  });
}
