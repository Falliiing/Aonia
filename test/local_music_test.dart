import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aonia/api/netease.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

void main() {
  late Directory root;
  late Directory home;
  late File wav;
  late int networkCalls;
  late NeteaseMusic client;

  NeteaseMusic open() => NeteaseMusic.local(
    home,
    httpClient: MockClient((_) async {
      networkCalls++;
      throw StateError('离线操作尝试联网');
    }),
  );

  setUp(() async {
    root = await Directory.systemTemp.createTemp('aonia-local-test-');
    home = Directory.fromUri(root.uri.resolve('library/'));
    wav = File.fromUri(root.uri.resolve('海 岸.wav'));
    final header = ByteData(48)
      ..setUint32(0, 0x52494646)
      ..setUint32(4, 40, Endian.little)
      ..setUint32(8, 0x57415645)
      ..setUint32(12, 0x666d7420)
      ..setUint32(16, 16, Endian.little)
      ..setUint16(20, 1, Endian.little)
      ..setUint16(22, 1, Endian.little)
      ..setUint32(24, 8000, Endian.little)
      ..setUint32(28, 16000, Endian.little)
      ..setUint16(32, 2, Endian.little)
      ..setUint16(34, 16, Endian.little)
      ..setUint32(36, 0x64617461)
      ..setUint32(40, 4, Endian.little);
    await wav.writeAsBytes(header.buffer.asUint8List());
    networkCalls = 0;
    client = open();
  });
  tearDown(() async {
    client.close();
    await root.delete(recursive: true);
    expect(networkCalls, 0);
  });

  test('a fresh library works offline; imported media, lyrics and likes survive restarting and deleting the source', () async {
    expect((await client.searchSongs(''))['body']['result']['songCount'], 0);
    final library = client.library!;
    final track = await library.importFile(
      wav,
      title: '潮 汐',
      artist: 'Echo',
      album: '湾',
      lyrics: '[00:01.00]海岸',
    );
    expect((await library.importFile(wav)).id, track.id);
    final before = await wav.readAsBytes();
    await wav.delete();
    await client.call(NeteaseEndpoint.like, {'id': track.id});
    client.close();
    client = open();
    expect(
      (await client.searchSongs(
        ' ecHO ',
      ))['body']['result']['songs'].single['name'],
      '潮 汐',
    );
    expect(
      (await client.searchSongs('湾', offset: 1))['body']['result']['songs'],
      isEmpty,
    );
    expect(
      (await client.playlistTracks(
        LocalMusicLibrary.favorites,
      ))['body']['songs'].single['id'],
      track.id,
    );
    expect(
      (await client.call(NeteaseEndpoint.playlistDetail, {
        'id': LocalMusicLibrary.all,
      }))['body']['playlist']['trackCount'],
      1,
    );
    expect(
      (await client.lyrics(track.id))['body']['lrc']['lyric'],
      '[00:01.00]海岸',
    );
    final reply = await client.playbackUrl(track.id);
    final url = Uri.parse(reply['body']['data'].single['url']);
    expect(url.scheme, 'file');
    expect(await File.fromUri(url).readAsBytes(), before);
    expect(
      (await client.call(NeteaseEndpoint.songDetail, {
        'ids': '${track.id},local:absent',
      }))['body']['songs'],
      hasLength(1),
    );
    expect(
      (await client.call(NeteaseEndpoint.checkMusic, {
        'id': track.id,
      }))['body']['success'],
      true,
    );
    expect(
      (await client.call(NeteaseEndpoint.songUrlMatch, {
        'id': track.id,
      }))['body']['data'],
      url.toString(),
    );
    await client.call(NeteaseEndpoint.songLike, {
      'id': track.id,
      'like': false,
    });
    expect(
      (await client.call(NeteaseEndpoint.likelist))['body']['ids'],
      isEmpty,
    );
    await File.fromUri(url).delete();
    expect(
      (await client.playbackUrl(track.id))['body']['data'].single['url'],
      isNull,
    );
    expect(
      (await client.call(NeteaseEndpoint.songUrlMatch, {
        'id': track.id,
      }))['status'],
      404,
    );
  });

  test('concurrent writers do not lose tracks or favorites', () async {
    final other = LocalMusicLibrary(home);
    final second = File.fromUri(root.uri.resolve('second.wav'));
    await second.writeAsBytes([...await wav.readAsBytes(), 1]);
    final imports = await Future.wait([
      client.library!.importFile(wav),
      other.importFile(second),
      other.importFile(wav),
    ]);
    expect(imports.first.title, '海 岸');
    expect(imports.first.id, imports.last.id);
    await Future.wait(
      imports.map((track) => other.setFavorite(track.id, true)),
    );
    expect(await other.tracks(favoritesOnly: true), hasLength(2));
    expect(await other.setFavorite('local:not-found', true), isFalse);
    expect(
      (await client.call(NeteaseEndpoint.like, {
        'id': 'local:absent',
      }))['status'],
      404,
    );
  });

  test('failed import and invalid or incompatible index do not destroy existing data', () async {
    final library = client.library!;
    final empty = File.fromUri(root.uri.resolve('empty.mp3'));
    await empty.create();
    await expectLater(library.importFile(empty), throwsFormatException);
    await expectLater(
      library.importFile(File.fromUri(root.uri.resolve('bad.txt'))),
      throwsFormatException,
    );
    await expectLater(
      library.importFile(wav, duration: const Duration(seconds: -1)),
      throwsFormatException,
    );
    expect(await library.tracks(), isEmpty);
    await library.importFile(wav);
    final index = File.fromUri(home.uri.resolve('library.json'));
    final document = jsonDecode(await index.readAsString());
    document['tracks'][0]['extension'] = '../wav';
    final bad = jsonEncode(document);
    await index.writeAsString(bad);
    await expectLater(library.importFile(wav), throwsFormatException);
    expect(await index.readAsString(), bad);
    await index.writeAsString('{"schema":999}');
    await expectLater(library.tracks(), throwsFormatException);
  });

  test(
    'unavailable account and online-only data never fall through to HTTP',
    () async {
      expect((await client.call(NeteaseEndpoint.loginStatus))['status'], 503);
      expect(
        (await client.call(NeteaseEndpoint.search, {'type': 100}))['status'],
        503,
      );
      expect((await client.playbackUrl('123'))['status'], 503);
      expect((await client.lyrics('local:unknown'))['status'], 404);
      expect(
        (await client.call(
          NeteaseEndpoint.innerVersion,
        ))['body']['data']['version'],
        upstreamVersion,
      );
      client.close();
      await expectLater(client.searchSongs(''), throwsStateError);
    },
  );

  test(
    'all registered operations refuse to start networking in default mode',
    () async {
      final local = NeteaseMusic(
        httpClient: MockClient((_) async {
          networkCalls++;
          throw StateError('network');
        }),
      );
      addTearDown(local.close);
      for (final endpoint in NeteaseEndpoint.values) {
        final result = await local.call(endpoint);
        final expected = switch (endpoint) {
          NeteaseEndpoint.innerVersion => 200,
          NeteaseEndpoint.loginQrCreate ||
          NeteaseEndpoint.decrypt ||
          NeteaseEndpoint.eapiDecrypt => 400,
          _ => 503,
        };
        expect(result['status'], expected, reason: endpoint.module);
      }
    },
  );

  test(
    'opt-in networking never sends local ids upstream, including mixed batches',
    () async {
      final online = NeteaseMusic.local(
        home,
        offline: false,
        httpClient: MockClient((_) async {
          networkCalls++;
          throw StateError('network');
        }),
      );
      addTearDown(online.close);
      final track = await online.library!.importFile(wav);
      final result = await online.call(NeteaseEndpoint.songUrlV1302, {
        'id': track.id,
      });
      expect(result['status'], 302);
      expect(Uri.parse(result['redirectUrl']).scheme, 'file');
      expect((await online.lyrics(track.id))['body']['code'], 200);
      expect(
        (await online.call(NeteaseEndpoint.songDetail, {
          'ids': ['123', track.id],
        }))['status'],
        400,
      );
      expect((await online.playbackUrl('123,${track.id}'))['status'], 400);
      final absent = NeteaseMusic(offline: false);
      addTearDown(absent.close);
      expect((await absent.playbackUrl(track.id))['status'], 404);
    },
  );

  test('public cache is available on a local search miss; signed media and sessions never persist', () async {
    final cache = client.catalog!;
    final query = {'keywords': 'sea', 'limit': 30, 'offset': 0, 'type': 1};
    final search = {
      'status': 200,
      'body': {
        'code': 200,
        'result': {
          'songCount': 1,
          'songs': [
            {'id': 7},
          ],
        },
      },
    };
    await cache.write(
      NeteaseEndpoint.cloudsearch,
      query,
      search,
      DateTime.now(),
    );
    expect((await client.searchSongs('sea'))['fromCache'], true);
    await client.library!.importFile(wav, title: 'Sea');
    expect(
      (await client.searchSongs(
        'sea',
      ))['body']['result']['songs'].first['local'],
      true,
    );
    for (final url in [
      'https://m7.music.126.net/test.mp3',
      'https://music.163.com/stream?signature=secret',
    ]) {
      await cache.write(
        NeteaseEndpoint.album,
        {'id': 7},
        {
          'status': 200,
          'body': {
            'code': 200,
            'data': {'url': url},
          },
        },
        DateTime.now(),
      );
      expect(await cache.read(NeteaseEndpoint.album, {'id': 7}), isNull);
    }
    client.restoreSession({'MUSIC_A': 'demo'});
    expect(
      (await client.call(NeteaseEndpoint.album, {'id': 7}))['status'],
      503,
    );
  });

  test('public metadata cache is durable, canonical, sanitized, and does not store authenticated results', () async {
    final catalog = OfflineCatalog(
      Directory.fromUri(root.uri.resolve('cache/')),
    );
    final gateway = NeteaseMusic(
      offline: false,
      catalog: catalog,
      sender: (path, data, options) async => {
        'status': 200,
        'body': {
          'code': 200,
          'lrc': {'lyric': 'wave'},
        },
        'cookie': ['SECRET=test'],
      },
    );
    addTearDown(gateway.close);
    await gateway.call(NeteaseEndpoint.lyric, {
      'id': 1,
      'nested': {'b': 2, 'a': 1},
    });
    final local = NeteaseMusic(
      catalog: catalog,
      httpClient: MockClient((_) async {
        networkCalls++;
        throw StateError('network');
      }),
    );
    addTearDown(local.close);
    final response = await local.call(NeteaseEndpoint.lyric, {
      'nested': {'a': 1, 'b': 2},
      'id': 1,
    });
    expect(response['fromCache'], true);
    expect(response['body']['lrc']['lyric'], 'wave');
    expect(response['cookie'], isEmpty);
    final stored = await catalog.directory
        .list()
        .where((file) => file is File)
        .cast<File>()
        .single;
    expect(await stored.readAsString(), isNot(contains('SECRET')));
    gateway.restoreSession({'MUSIC_U': 'test'});
    await gateway.lyrics('private');
    expect(
      await catalog.read(NeteaseEndpoint.lyric, {'id': 'private'}),
      isNull,
    );
    expect(
      catalog.accepts(NeteaseEndpoint.lyric, {
        'x': [
          {'Token': 'secret'},
        ],
      }),
      false,
    );
    expect(catalog.accepts(NeteaseEndpoint.songUrlV1, {}), false);
    await catalog.write(
      NeteaseEndpoint.lyric,
      {'id': 2},
      {
        'status': 200,
        'body': {'code': 200, 'cookie': 'secret'},
      },
      DateTime.now(),
    );
    expect(await catalog.read(NeteaseEndpoint.lyric, {'id': 2}), isNull);
    await stored.writeAsString('corrupt');
    expect(
      (await local.call(NeteaseEndpoint.lyric, {
        'id': 1,
        'nested': {'b': 2, 'a': 1},
      }))['status'],
      503,
    );
  });
}
