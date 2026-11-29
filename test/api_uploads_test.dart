import 'dart:convert';
import 'dart:typed_data';

import 'package:aonia/api/netease.dart';
import 'package:aonia/api/src/module_context.dart' show answer;
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

ResourceReply reply(String text, [Map<String, String> headers = const {}]) =>
    ResourceReply(200, Uint8List.fromList(utf8.encode(text)), headers);

void main() {
  final audio = MusicUpload(
    'My. Music.MP3',
    Uint8List.fromList([1, 2, 3]),
    contentType: 'audio/mpeg',
  );
  final image = MusicUpload(
    'art.jpg',
    Uint8List.fromList([24]),
    contentType: 'image/jpeg',
  );
  const token = {
    'resourceId': 12,
    'docId': 13,
    'token': 'test-token',
    'objectKey': 'music/key',
  };

  test('cloud upload checks digest, skips existing bytes, publishes only after saving metadata', () async {
    for (final scenario in [
      'upload',
      'skip',
      'metadata failed',
      'no resource',
    ]) {
      final steps = <String>[];
      final music = NeteaseMusic(
        offline: false,
        sender: (path, data, options) async {
          steps.add(path);
          if (path.endsWith('upload/check')) {
            expect(data['md5'], md5.convert(audio.bytes).toString());
            return answer({
              'code': 200,
              'songId': 20,
              'needUpload': scenario == 'upload',
            });
          }
          if (path.endsWith('token/alloc')) {
            return answer({
              'code': 200,
              'result': scenario == 'no resource' ? {} : token,
            });
          }
          if (path.endsWith('info/v2')) {
            expect(data['filename'], audio.name);
            expect(data['song'], 'My_Music');
            return answer({
              'code': scenario == 'metadata failed' ? 400 : 200,
              'songId': 21,
            });
          }
          expect(path, '/api/cloud/pub/v2');
          expect(data['songid'], 21);
          return answer({'code': 200, 'published': true});
        },
        resource: (method, uri, {headers = const {}, bytes}) async {
          steps.add(method);
          if (method == 'GET') {
            return reply('{"upload":["http://nosup-hz1.127.net"]}');
          }
          expect(uri.scheme, 'https');
          expect(headers['x-nos-token'], 'test-token');
          expect(bytes, audio.bytes);
          return reply('{}');
        },
      );
      addTearDown(music.close);
      expect((await music.call(NeteaseEndpoint.cloud))['status'], 400);
      final result = await music.call(NeteaseEndpoint.cloud, {
        'songFile': audio,
      });
      expect(steps.contains('POST'), scenario == 'upload');
      if (scenario == 'metadata failed' || scenario == 'no resource') {
        expect(steps, isNot(contains('/api/cloud/pub/v2')));
        expect(result['body']['code'], scenario == 'no resource' ? 502 : 400);
      } else {
        expect(result['body']['published'], true);
      }
    }
  });

  test(
    'upload token does not disclose credentials to arbitrary hosts or paths',
    () async {
      for (final scenario in [
        'valid',
        'invalid host',
        'invalid key',
        'no token',
        'no host',
      ]) {
        final music = NeteaseMusic(
          offline: false,
          sender: (path, data, options) async => path.endsWith('upload/check')
              ? answer({'code': 200, 'songId': 20, 'needUpload': true})
              : answer({
                  'code': 200,
                  'result': scenario == 'no token'
                      ? {}
                      : {
                          ...token,
                          if (scenario == 'invalid key') 'objectKey': '../x',
                        },
                }),
          resource: (method, uri, {headers = const {}, bytes}) async {
            expect(method, 'GET');
            return reply(
              jsonEncode({
                'upload': scenario == 'no host'
                    ? []
                    : [
                        scenario == 'invalid host'
                            ? 'https://example.com'
                            : 'https://nosup-hz1.127.net',
                      ],
              }),
            );
          },
        );
        addTearDown(music.close);
        expect(
          (await music.call(NeteaseEndpoint.cloudUploadToken))['status'],
          400,
        );
        final result = await music.call(NeteaseEndpoint.cloudUploadToken, {
          'md5': 'digest',
          'fileSize': 3,
          'filename': audio.name,
        });
        expect(result['status'], scenario == 'valid' ? 200 : 502);
        if (scenario == 'valid') {
          expect(
            result['body']['data']['uploadUrl'],
            startsWith('https://nosup-hz1.127.net/'),
          );
        }
      }
    },
  );

  test('avatar and playlist cover share image allocation; mutation uses the returned image id', () async {
    for (final endpoint in [
      NeteaseEndpoint.avatarUpload,
      NeteaseEndpoint.playlistCoverUpdate,
    ]) {
      final music = NeteaseMusic(
        offline: false,
        sender: (path, data, options) async {
          if (path.endsWith('token/alloc')) {
            expect(data['bucket'], 'yyimgs');
            return answer({'code': 200, 'result': token});
          }
          expect(
            data[endpoint == NeteaseEndpoint.avatarUpload
                ? 'imgid'
                : 'coverImgId'],
            13,
          );
          return answer({'code': 200});
        },
        resource: (method, uri, {headers = const {}, bytes}) async {
          expect(headers['Content-Type'], 'image/jpeg');
          expect(bytes, image.bytes);
          return reply('');
        },
      );
      addTearDown(music.close);
      expect((await music.call(endpoint))['status'], 400);
      expect(
        (await music.call(endpoint, {
          'imgFile': image,
          'id': '1',
        }))['body']['data']['imgId'],
        13,
      );
    }
  });

  test('voice splits at 10 MiB, completes ordered ETags, chooses uploaded cover, stops on unconfirmed part', () async {
    final large = MusicUpload('voice.mp3', Uint8List(10 * 1024 * 1024 + 1));
    for (final scenario in [
      'image',
      'existing cover',
      'no etag',
      'no upload id',
    ]) {
      final parts = <int>[], validations = <String>[];
      final music = NeteaseMusic(
        offline: false,
        sender: (path, data, options) async {
          if (path.endsWith('token/alloc')) {
            return answer({'code': 200, 'result': token});
          }
          final voice = jsonDecode(data['voiceData']).single;
          expect(voice['coverImgId'], scenario == 'image' ? 13 : 8);
          expect(voice['composedSongs'], ['9', '10']);
          expect(options['uploadToken'], 'test-token');
          validations.add(data['dupkey']);
          return answer({'code': 200, 'data': 'published'});
        },
        resource: (method, uri, {headers = const {}, bytes}) async {
          if (uri.host == 'nosup-hz1.127.net') return reply('');
          if (uri.query == 'uploads') {
            return reply(
              scenario == 'no upload id'
                  ? '<result/>'
                  : '<result><UploadId>fixture</UploadId></result>',
            );
          }
          if (method == 'PUT') {
            expect(uri.queryParameters['partNumber'], '${parts.length + 1}');
            parts.add(bytes!.length);
            return reply('', {
              if (scenario != 'no etag') 'etag': 'e&${parts.length}',
            });
          }
          expect(
            XmlDocument.parse(utf8.decode(bytes!))
                .findAllElements('ETag')
                .map((element) => element.innerText),
            ['e&1', 'e&2'],
          );
          return reply('');
        },
      );
      addTearDown(music.close);
      expect((await music.call(NeteaseEndpoint.voiceUpload))['status'], 400);
      final result = await music.call(NeteaseEndpoint.voiceUpload, {
        'songFile': large,
        'coverImgId': 8,
        if (scenario == 'image') 'imgFile': image,
        'composedSongs': '9,10',
      });
      if (scenario.startsWith('no ')) {
        expect(result['status'], 502);
        expect(validations, isEmpty);
      } else {
        expect(result['body']['data'], 'published');
        expect(parts, [10 * 1024 * 1024, 1]);
        expect(validations.toSet(), hasLength(2));
      }
    }
  });
}
