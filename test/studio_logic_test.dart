import 'dart:async';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/library/native_audio.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/studio/track.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/studio_fixture.dart';

class _DelayedStudio extends TestStudio {
  final permission = Completer<void>(), closed = Completer<void>();
  int selections = 0;
  @override
  Future<int> importAudio() async {
    selections++;
    await permission.future;
    return super.importAudio();
  }

  @override
  Future<void> close() async {
    await super.close();
    closed.complete();
  }
}

class _NetworkSpeaker extends TestAudio implements NetworkAudioOutput {
  final urls = <Uri>[];
  @override
  Future<void> playUrl(Uri address) async => urls.add(address);
}

class _Bundle extends CachingAssetBundle {
  final requests = <String>[];
  @override
  Future<ByteData> load(String key) async {
    requests.add(key);
    return ByteData.sublistView(Uint8List.fromList([1, 2, 3, 4]), 1, 3);
  }
}

void main() {
  group('StudioController', () {
    late TestStudio backend;
    late StudioController studio;
    setUp(() {
      backend = TestStudio();
      studio = StudioController(backend);
    });
    tearDown(() => studio.dispose());

    test('initialization retries, imports refresh and searches use on-device fields', () async {
      backend.broken = true;
      await studio.initialize();
      expect(studio.ready, false);
      expect(studio.loadError, isNotNull);
      backend.broken = false;
      await studio.initialize();
      expect(studio.ready, true);
      expect(studio.loadError, isNull);
      expect(studio.localResults(' TIDAL ').single, sessions.first);
      expect(studio.localResults('地表来信'), sessions);
      await studio.importAudio();
      expect(studio.noticeNumber, 0);
      final imported = StudioTrack.fromCloud({'id': 12, 'name': '玻璃海岸'})!;
      backend.imports = [imported];
      await studio.importAudio();
      expect(studio.localResults('玻璃').single.id, imported.id);
      expect(studio.notice, '已导入 1 首');
      backend.failImport = true;
      await studio.importAudio();
      expect(studio.importing, false);
      expect(studio.notice, '部分文件未能导入');
      expect(backend.terms, isEmpty);
    });

    test('rapid favorite taps serialize and a write failure does not falsify the saved state', () async {
      final track = sessions.first;
      await Future.wait([
        studio.toggleFavorite(track),
        studio.toggleFavorite(track),
      ]);
      expect(studio.liked(track), false);
      await studio.toggleFavorite(track);
      backend.failSave = true;
      await studio.toggleFavorite(track);
      expect(studio.liked(track), true);
      expect(studio.notice, '未能保存收藏');
      backend.failSave = false;
      await studio.toggleFavorite(track);
      expect(studio.favorites, isEmpty);
    });

    test('play, pause, resume, wrap and bounded seeks; progress does not rebuild the whole room', () async {
      await studio.skip(1);
      await studio.seek(const Duration(seconds: 10));
      expect(backend.output.calls, isEmpty);
      await studio.toggle(sessions.first, []);
      expect(studio.queue, [sessions.first]);
      await Future.wait([
        studio.toggle(sessions.first, sessions),
        studio.toggle(sessions.first, sessions),
      ]);
      expect(backend.output.calls, ['pause', 'resume']);
      var rebuilds = 0;
      studio.addListener(() => rebuilds++);
      backend.output.durations.add(Duration.zero);
      backend.output.durations.add(const Duration(seconds: 18));
      backend.output.positions.add(const Duration(seconds: 4));
      expect(rebuilds, 0);
      expect(studio.timeline.value, (
        position: const Duration(seconds: 4),
        total: const Duration(seconds: 18),
      ));
      await studio.seek(const Duration(seconds: -2));
      await studio.seek(const Duration(seconds: 400));
      expect(backend.output.calls.sublist(2), ['seek:0', 'seek:18000']);
      await studio.play(sessions.first, sessions);
      await studio.skip(-1);
      expect(studio.current, sessions.last);
      await studio.skip(1);
      expect(studio.current, sessions.first);
      expect(() => studio.queue.clear(), throwsUnsupportedError);
    });

    test(
      'completion advances once, ends at the last song and can replay it',
      () async {
        await studio.play(sessions[1], sessions);
        backend.output.phases.add(PlaybackPhase.completed);
        backend.output.phases.add(PlaybackPhase.completed);
        await Future<void>.delayed(Duration.zero);
        expect(backend.played, [sessions[1].id, sessions.last.id]);
        backend.output.phases.add(PlaybackPhase.completed);
        await Future<void>.delayed(Duration.zero);
        expect(studio.phase, PlaybackPhase.completed);
        expect(studio.playing, false);
        expect(backend.played.length, 2);
        await studio.toggle(sessions.last, sessions);
        expect(backend.played.last, sessions.last.id);
        expect(studio.playing, true);
      },
    );

    test('denied source preserves current track, queue and position; engine errors are recoverable', () async {
      await studio.play(sessions.first, sessions);
      await studio.seek(const Duration(seconds: 7));
      final before = studio.timeline.value;
      backend.denyPlayback = true;
      await studio.play(sessions[1], [sessions[1]]);
      expect(studio.current, sessions.first);
      expect(studio.timeline.value, before);
      expect(studio.queue, sessions);
      expect(studio.notice, '这首歌暂无授权播放地址');
      backend.output.positions.addError(StateError('device disconnected'));
      expect(studio.playing, false);
      expect(studio.notice, '播放中断，请重试');
      backend.denyPlayback = false;
      await studio.toggle(sessions.first, sessions);
      expect(studio.playing, true);
    });
  });

  test('concurrent import shares the chooser and closing waits for its outstanding result', () async {
    final backend = _DelayedStudio();
    final studio = StudioController(backend);
    final first = studio.importAudio(), second = studio.importAudio();
    expect(backend.selections, 1);
    studio.dispose();
    await studio.importAudio();
    await studio.initialize();
    expect(backend.closed.isCompleted, false);
    backend.permission.complete();
    await Future.wait([first, second, backend.closed.future]);
    expect(backend.selections, 1);
  });

  group('NativeStudio', () {
    late Directory root;
    late LocalMusicLibrary library;
    late _NetworkSpeaker output;
    late _Bundle assets;
    late NativeStudio studio;
    late Map<String, dynamic> reply;
    late List<String> paths;
    late int connections;
    late List<AudioImport> picks;
    NativeStudio open(AudioOutput speaker) => NativeStudio(
      LocalPlayer(library, speaker, () async => picks),
      bundle: assets,
      online: () {
        connections++;
        return NeteaseMusic(
          offline: false,
          sender: (path, data, options) async {
            paths.add(path);
            return reply;
          },
        );
      },
    );
    setUp(() async {
      root = await Directory.systemTemp.createTemp('aonia-studio-');
      library = LocalMusicLibrary(root);
      output = _NetworkSpeaker();
      assets = _Bundle();
      connections = 0;
      paths = [];
      picks = [];
      reply = {
        'status': 200,
        'body': {'code': 200},
      };
      studio = open(output);
    });
    tearDown(() async {
      await studio.close();
      await root.delete(recursive: true);
    });

    test('offline sessions use the correct asset byte range, cache on disk and never construct a service', () async {
      expect((await studio.collection()).tracks, isEmpty);
      final track = sessions.first;
      await studio.play(track);
      await studio.play(track);
      expect(assets.requests, ['assets/audio/tidal.wav']);
      expect(output.calls, ['file:tidal.wav', 'file:tidal.wav']);
      expect(
        await File.fromUri(root.uri.resolve('sessions-v1/tidal.wav'))
            .readAsBytes(),
        [2, 3],
      );
      expect(await studio.lyrics(track), isEmpty);
      expect(connections, 0);
    });

    test('import, deduplication, local playback, metadata and mixed favorites survive a restart offline', () async {
      final source = AudioImport('拾光.wav', () => Stream.value([4, 7]));
      picks = [source, source];
      expect(await studio.importAudio(), 1);
      expect(await studio.importAudio(), 0);
      final imported = (await studio.collection()).tracks.single;
      await studio.favorite(imported, true);
      final tagged = StudioTrack.fromLocal(
        await library.importAudio(
          '第二首.mp3',
          () => Stream.value([1, 9]),
          artist: 'Aonia',
          lyrics: '本地歌词',
        ),
      );
      await studio.play(tagged);
      expect(await studio.lyrics(tagged), '本地歌词');
      expect(output.calls.single, endsWith('.mp3'));
      final cloud = StudioTrack.fromCloud({
        'id': '7',
        'name': '星光',
        'artists': [
          {'name': '甲'},
          {},
          {'name': '乙'},
        ],
        'album': {'name': '岛'},
        'duration': 92000,
      })!;
      await studio.favorite(cloud, true);
      await studio.favorite(sessions.last, true);
      await studio.close();
      studio = open(_NetworkSpeaker());
      final restored = await studio.collection();
      expect(restored.tracks.map((track) => track.id), [
        tagged.id,
        imported.id,
      ]);
      expect(restored.favorites.map((track) => track.id), [
        imported.id,
        sessions.last.id,
        cloud.id,
      ]);
      expect(restored.favorites.last.credit, '甲 / 乙');
      expect(restored.favorites.last.matches('岛'), true);
      expect(clockText(restored.favorites.last.duration), '1:32');
      await studio.favorite(cloud, false);
      await studio.favorite(imported, false);
      expect((await studio.collection()).favorites.single.id, sessions.last.id);
      expect(connections, 0);
    });

    test('ignores invalid bookmark entries, reports an invalid index and a missing local favorite', () async {
      final file = File.fromUri(root.uri.resolve('bookmarks-v1.json'));
      await file.writeAsString(
        '[null,{"session":"unknown"},{"id":4,"name":""},{"session":"session:dunes"}]',
      );
      expect((await studio.collection()).favorites.single, sessions[1]);
      await file.writeAsString('{}');
      await expectLater(studio.collection(), throwsFormatException);
      final local = await library.importAudio(
        'gone.wav',
        () => Stream.value([1]),
      );
      await File.fromUri(root.uri.resolve('library.json')).delete();
      await expectLater(
        studio.favorite(StudioTrack.fromLocal(local), true),
        throwsA(isA<FileSystemException>()),
      );
      expect(connections, 0);
    });

    test('explicit search filters malformed songs and reuses the direct client for lyrics', () async {
      reply['body'] = {
        'code': 200,
        'result': {
          'songs': [
            null,
            {'id': 'bad', 'name': 'invalid'},
            {'id': 1, 'name': ' '},
            {'id': 2, 'name': '月光', 'ar': 'invalid', 'al': {}, 'dt': -50},
          ],
        },
      };
      final hit = (await studio.searchCloud('月')).single;
      expect(hit.remoteId, '2');
      expect(hit.credit, '未知艺术家');
      expect(hit.duration, Duration.zero);
      reply['body'] = {
        'code': 200,
        'lrc': {'lyric': '[00:05]月光'},
      };
      expect(await studio.lyrics(hit), '[00:05]月光');
      reply['body'] = {'code': 200};
      expect(await studio.lyrics(hit), '');
      expect(await studio.searchCloud('空'), isEmpty);
      expect(paths, [
        '/api/cloudsearch/pc',
        '/api/song/lyric',
        '/api/song/lyric',
        '/api/cloudsearch/pc',
      ]);
      reply['status'] = 503;
      await expectLater(studio.searchCloud('重试'), throwsA(isA<StudioError>()));
      expect(connections, 1);
    });

    test('only playable official music addresses reach the output, with original signed query and HTTPS', () async {
      final track = StudioTrack.fromCloud({'id': 6, 'name': '授权样本'})!;
      Future<void> withData(Object? entries, [NativeStudio? instance]) {
        reply['body'] = {'code': 200, 'data': entries};
        return (instance ?? studio).play(track);
      }

      for (final entries in [
        null,
        [],
        [null],
        [
          {'url': null},
        ],
        [
          {'url': 'https://music.163.com/a', 'code': 403},
        ],
        [
          {'url': 'https://music.126.net.invalid/a'},
        ],
        [
          {'url': 'https://name@music.163.com/a'},
        ],
        [
          {'url': 'file:///a.wav'},
        ],
      ]) {
        await expectLater(withData(entries), throwsA(isA<StudioError>()));
      }
      expect(output.urls, isEmpty);
      const good = [
        {'url': 'http://m1.music.126.net/song.mp3?token=abc', 'code': 200},
      ];
      await withData(good);
      expect(
        output.urls.single.toString(),
        'https://m1.music.126.net/song.mp3?token=abc',
      );
      expect(paths.toSet(), {'/api/song/enhance/player/url/v1'});
      final fileOnly = open(TestAudio());
      try {
        await expectLater(
          withData(good, fileOnly),
          throwsA(
            isA<StudioError>().having(
              (error) => error.message,
              'message',
              '当前设备不支持在线播放',
            ),
          ),
        );
      } finally {
        await fileOnly.close();
      }
    });
  });
}
