import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/service.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/studio/playback_memory.dart';
import 'package:aonia/studio/track.dart';
import 'package:aonia/ui/sheets.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/studio_fixture.dart';

const upload = {
  'songId': 29,
  'songName': '海岸',
  'simpleSong': {'id': 18, 'dt': 80000},
};
const unmatched = {
  'songId': 30,
  'fileName': '音轨.wav',
  'simpleSong': {'id': 0},
};
Json reply(Json body, {int status = 200}) => {
  'status': status,
  'body': {'code': status, ...body},
};

void main() {
  test(
    'cloud shelves and saved queue keep the upload and catalogue IDs distinct',
    () async {
      final root = await Directory.systemTemp.createTemp('aonia-cloud-lyrics-');
      addTearDown(() => root.delete(recursive: true));
      final response = reply({
        'data': [upload, unmatched],
      });
      final shelf = await SocialApi((_, _) async => response).cloudTracks(0);
      final tracks = shelf.items;
      expect(tracks.map((track) => track.remoteId), ['29', '30']);
      expect(tracks.first.cloudLyricSource, (uploadId: '29', catalogId: '18'));
      expect(tracks.last.cloudLyricSource, (uploadId: '30', catalogId: null));
      for (final endpoint in [
        NeteaseEndpoint.userCloud,
        NeteaseEndpoint.userCloudDetail,
      ]) {
        expect(
          FeatureReply(response)
              .tracks(endpoint)
              .map((track) => track.toRecord()),
          tracks.map((track) => track.toRecord()),
        );
      }
      final storage = PlaybackMemory(root);
      await storage.write(
        tracks,
        tracks.first,
        const Duration(seconds: 9),
        QueueMode.sequential,
        false,
      );
      final saved = (await storage.read())!;
      expect(saved.current?.remoteId, '29');
      expect(saved.current?.cloudLyricSource, tracks.first.cloudLyricSource);
      expect(saved.position, const Duration(seconds: 9));
    },
  );

  test('cloud lyrics use the account and upload id, then fall back to the explicit match', () async {
    final root = await Directory.systemTemp.createTemp('aonia-cloud-lyrics-');
    addTearDown(() => root.delete(recursive: true));
    final calls = <(String, Object?, Object?)>[];
    var viewer = '61';
    Json fromDrive = reply({
      'data': {
        'lrc': {'lyric': '[00:01]网盘歌词'},
      },
    });
    Json fromCatalog = reply({
      'lrc': {'lyric': '[00:02]匹配歌曲歌词'},
    });
    final studio = NativeStudio(
      root,
      TestAudio(),
      online: () => NeteaseMusic(
        offline: false,
        sender: (path, data, _) async {
          final args = data as Map;
          calls.add((path, args['songId'] ?? args['id'], args['userId']));
          return switch (path) {
            '/api/w/nuser/account/get' => reply({
              'profile': {'userId': viewer, 'nickname': '听众'},
            }),
            '/api/cloud/lyric/get' => fromDrive,
            '/api/song/lyric' => fromCatalog,
            _ => throw StateError('Unexpected $path'),
          };
        },
      ),
    );
    addTearDown(studio.close);
    final song = StudioTrack.fromCloudUpload(upload)!;
    expect(await studio.lyrics(song), '[00:01]网盘歌词');
    expect(calls, [
      ('/api/w/nuser/account/get', null, null),
      ('/api/cloud/lyric/get', '29', '61'),
    ]);
    calls.clear();

    viewer = '62';
    fromDrive = reply({
      'data': {
        'lyric': {'lyric': '[ar:未提供歌词]'},
      },
    });
    final restored = StudioTrack.fromCloud(song.toRecord())!;
    expect(await studio.lyrics(restored), '[00:02]匹配歌曲歌词');
    expect(calls, [
      ('/api/w/nuser/account/get', null, null),
      ('/api/cloud/lyric/get', '29', '62'),
      ('/api/song/lyric', '18', null),
    ]);
    calls.clear();

    fromDrive = reply({}, status: 404);
    expect(await studio.lyrics(song), '[00:02]匹配歌曲歌词');
    calls.clear();
    expect(
      await studio.lyrics(StudioTrack.fromCloudUpload(unmatched)!),
      isEmpty,
    );
    expect(calls, [
      ('/api/w/nuser/account/get', null, null),
      ('/api/cloud/lyric/get', '30', '62'),
    ]);
    calls.clear();

    final catalogueTrack = StudioTrack.fromCloud({'id': 33, 'name': '普通歌曲'})!;
    expect(await studio.lyrics(catalogueTrack), '[00:02]匹配歌曲歌词');
    expect(calls, [('/api/song/lyric', '33', null)]);
    fromCatalog = reply({'nolyric': true});
    expect(await studio.lyrics(catalogueTrack), isEmpty);
  });

  testWidgets('open cloud lyrics do not reuse the previous account result', (
    tester,
  ) async {
    var user = '第一位听众', requests = 0;
    final backend = TestStudio()
      ..readLyrics = (_) async {
        requests++;
        return '[00:00]$user';
      };
    final controller = StudioController(backend);
    addTearDown(controller.dispose);
    final track = StudioTrack.fromCloudUpload(upload)!;
    await tester.pumpWidget(
      CupertinoApp(
        home: TrackLyrics(studio: controller, track: track),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(user), findsOneWidget);
    expect(await controller.lyricsFor(track), '[00:00]第一位听众');
    expect(requests, 1);

    user = '另一位听众';
    controller.refreshAccount();
    await tester.pumpAndSettle();
    expect(find.text('第一位听众'), findsNothing);
    expect(find.text(user), findsOneWidget);
    expect(requests, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
