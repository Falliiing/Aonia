import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/catalog.dart';
import 'package:aonia/features/service.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/studio/backend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/studio_fixture.dart';

typedef Endpoint = NeteaseEndpoint;
Json reply(dynamic body, {int status = 200}) => {
  'status': status,
  'body': body,
};

class DispatchProbe extends NeteaseMusic {
  @override
  Future<Json> call(Endpoint endpoint, [Json parameters = const {}]) async => {
    'module': endpoint.module,
    'query': parameters,
  };
}

void main() {
  test('every shipped upstream route, feature form and named SDK entry selects the correct handler', () async {
    final probe = DispatchProbe();
    addTearDown(probe.close);
    expect(MusicFeature.all.length, 459);
    expect(MusicFeature.byEndpoint.keys.toSet(), probe.supportedEndpoints);
    expect(
      MusicFeature.all.map((feature) => feature.group).toSet(),
      FeatureGroup.values.toSet(),
    );
    for (final item in MusicFeature.all) {
      final endpoint = item.endpoint;
      final args = {'payload': endpoint.index};
      expect(await probe.operations[endpoint](args), {
        'module': endpoint.module,
        'query': args,
      });
      expect(
        await probe.callRoute(endpoint.path, args),
        await probe.callRoute(endpoint.module, args),
      );
      expect(Endpoint.resolve(endpoint.path), endpoint);
      expect(item.fields.toSet(), hasLength(item.fields.length));
      expect(item.fields, isNot(contains('proxy')));
      expect(MusicFeature.search(endpoint.module), contains(item));
    }
    expect((await probe.callRoute('/not-a-module'))['status'], 404);
    expect(MusicFeature.search('歌单', FeatureGroup.cloud), isEmpty);
    expect(
      MusicFeature.search('声 音').map((item) => item.endpoint),
      contains(Endpoint.voiceUpload),
    );
    expect(Endpoint.dailySignin.path, '/daily_signin');
    expect(
      (await probe.operations.playlistCreate({'name': '测试'}))['module'],
      'playlist_create',
    );
  });

  test('forms preserve string IDs, JSON types and actual file bytes, and reject missing or malformed values', () {
    MusicFeature feature(Endpoint endpoint) =>
        MusicFeature.byEndpoint[endpoint]!;
    final create = feature(Endpoint.playlistCreate);
    expect(create.needsConfirmation, true);
    expect(() => create.parameters({}), throwsFormatException);
    expect(
      create.parameters({
        'name': '星 河',
      }, extra: '{"privacy":10,"type":"NORMAL"}'),
      {'name': '星 河', 'privacy': 10, 'type': 'NORMAL'},
    );
    expect(
      () => create.parameters({'name': 'a'}, extra: '[]'),
      throwsFormatException,
    );
    final batch = feature(Endpoint.batch);
    expect(
      batch.parameters(
        {},
        extra: '{"/api/song/detail":{"id":5}}',
      )['/api/song/detail'],
      {'id': 5},
    );
    final upload = feature(Endpoint.cloud);
    final file = MusicUpload('本机.mp3', Uint8List.fromList([1, 2]));
    expect(
      () => upload.parameters({}, extra: '{"songFile":"my-file.mp3"}'),
      throwsFormatException,
    );
    expect(
      upload.parameters({}, files: {'songFile': file})['songFile'],
      same(file),
    );
    expect(
      feature(
        Endpoint.api,
      ).parameters({'data': '{"id":[1,2]}', 'uri': '/api/test', 'empty': ' '}),
      {
        'data': {
          'id': [1, 2],
        },
        'uri': '/api/test',
      },
    );
    expect(
      feature(Endpoint.songDetail).parameters({'ids': '001,002'})['ids'],
      '001,002',
    );
    expect(feature(Endpoint.innerVersion).local, true);
    expect(feature(Endpoint.userCloudDel).needsConfirmation, true);
    expect(feature(Endpoint.verifyGetQr).local, false);
    expect(feature(Endpoint.toplist).needsConfirmation, false);
  });

  test('typed results follow playlist IDs, identify genuine song lists, preserve errors and hide credentials', () {
    final charts = FeatureReply(
      reply({
        'code': 200,
        'list': [
          {'name': '榜单', 'id': 21, 'trackCount': 2},
          null,
        ],
      }),
    );
    final chart = charts.rows(Endpoint.toplist).single;
    expect(chart.next, Endpoint.playlistTrackAll);
    expect(chart.parameters, {'id': '21'});
    expect(charts.tracks(Endpoint.toplist), isEmpty);
    final songs = FeatureReply(
      reply({
        'code': 200,
        'songs': [
          {
            'id': 2,
            'name': '云',
            'ar': [
              {'name': '作者'},
            ],
          },
          {},
        ],
      }),
    );
    expect(songs.tracks(Endpoint.playlistTrackAll).single.credit, '作者');
    final comments = FeatureReply(
      reply({
        'code': 200,
        'data': {
          'comments': [
            {
              'content': '回复',
              'user': {'nickname': '甲'},
            },
          ],
        },
      }),
    );
    expect(comments.rows(Endpoint.commentNew).single.detail, '甲');
    final fail = FeatureReply(
      reply({
        'status': 200,
        'body': {'code': 403, 'message': '不允许操作'},
      }),
    );
    expect(fail.ok, false);
    expect(fail.message, '不允许操作');
    expect(fail.requireSuccess, throwsA(isA<FeatureFailure>()));
    final protected = FeatureReply({
      'status': 200,
      'body': {
        'data': [
          {'uploadToken': 'do-not-show', 'title': '消息'},
        ],
      },
      'cookie': ['private'],
    });
    expect(protected.display, contains('消息'));
    expect(protected.display, isNot(contains('do-not-show')));
    expect(protected.display, isNot(contains('private')));
    expect(
      FeatureReply({
        'status': 302,
        'redirectUrl': 'https://music.163.com/a',
        'body': '',
      }).ok,
      true,
    );
  });

  test('account workflow uses a genuine generated QR and handles waiting, scanned, expired, authorized and failure', () async {
    var status = 801, mode = 'normal';
    final music = NeteaseMusic();
    addTearDown(music.close);
    final flow = AccountFlow((endpoint, args) async {
      if (endpoint == Endpoint.loginQrKey) {
        return reply({
          'code': 200,
          'data': mode == 'no-key' ? {} : {'unikey': 'u & 15'},
        });
      }
      if (endpoint == Endpoint.loginQrCreate) {
        expect(args['key'], 'u & 15');
        return mode == 'no-image'
            ? reply({'code': 200})
            : music.operations.loginQrCreate(args);
      }
      expect(args['key'], 'u & 15');
      expect(args['timestamp'], isA<int>());
      return reply({'code': status}, status: mode == 'offline' ? 503 : 200);
    });
    final code = await flow.start();
    expect(code.image.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    for (final pair in [
      (801, QrPhase.waiting),
      (802, QrPhase.scanned),
      (800, QrPhase.expired),
      (803, QrPhase.authorized),
    ]) {
      status = pair.$1;
      expect(await flow.check(code.key), pair.$2);
    }
    status = 500;
    await expectLater(flow.check(code.key), throwsA(isA<FeatureFailure>()));
    mode = 'offline';
    await expectLater(flow.check(code.key), throwsA(isA<FeatureFailure>()));
    for (final failure in ['no-key', 'no-image']) {
      mode = failure;
      await expectLater(flow.start(), throwsA(isA<FeatureFailure>()));
    }
  });

  test('native feature calls are lazy, preserve session across account and playlist calls, then sign out', () async {
    final directory = await Directory.systemTemp.createTemp('aonia-features-');
    final player = LocalPlayer(
      LocalMusicLibrary(directory),
      TestAudio(),
      () async => [],
    );
    var connections = 0, requests = 0;
    final studio = NativeStudio(
      player,
      online: () {
        connections++;
        return NeteaseMusic(
          offline: false,
          httpClient: MockClient((request) async {
            requests++;
            if (request.url.path.endsWith('/qrcode/client/login')) {
              return http.Response(
                '{"code":803}',
                200,
                headers: {
                  'set-cookie': 'MUSIC_U=example; Domain=music.163.com; Path=/',
                },
              );
            }
            final cookie = request.headers['Cookie'] ?? '';
            if (requests <= 3) {
              expect(cookie, contains('MUSIC_U=example'));
            } else {
              expect(cookie, isNot(contains('MUSIC_U=example')));
            }
            return http.Response(
              jsonEncode({
                'code': 200,
                'profile': {'userId': 8},
              }),
              200,
            );
          }),
        );
      },
    );
    addTearDown(() async {
      await studio.close();
      await directory.delete(recursive: true);
    });
    await studio.collection();
    expect(
      (await studio.runFeature(
        Endpoint.innerVersion,
        {},
      ))['body']['data']['version'],
      upstreamVersion,
    );
    expect(connections, 0);
    await studio.runFeature(Endpoint.loginQrCheck, {
      'key': 'selected',
      'crypto': 'api',
    });
    await studio.runFeature(Endpoint.userPlaylist, {
      'uid': '8',
      'crypto': 'api',
    });
    await studio.runFeature(Endpoint.logout, {'crypto': 'api'});
    await studio.runFeature(Endpoint.userAccount, {'crypto': 'api'});
    expect(requests, 4);
    expect(connections, 1);
  });

  test('official proofs are scoped to one action and absent proofs are rejected without fabricating success', () async {
    final directory = await Directory.systemTemp.createTemp('aonia-proofs-');
    final studio = NativeStudio(
      LocalPlayer(LocalMusicLibrary(directory), TestAudio(), () async => []),
    );
    addTearDown(() async {
      await studio.close();
      await directory.delete(recursive: true);
    });
    final results = await Future.wait([
      studio.runFeature(
        Endpoint.registerChecktokenV2,
        {},
        verification: 'legitimate-1',
      ),
      studio.runFeature(
        Endpoint.registerChecktokenV3,
        {},
        verification: 'legitimate-2',
      ),
      studio.runFeature(Endpoint.registerChecktokenV2, {}),
    ]);
    expect(results.map((item) => item['body']['token']), [
      'legitimate-1',
      'legitimate-2',
      '',
    ]);
    expect(results.last['status'], 403);
    expect(results.last['body']['registered'], false);
  });
}
