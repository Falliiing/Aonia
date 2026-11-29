import 'dart:convert';

import 'package:aonia/api/netease.dart';
import 'package:aonia/api/src/module_context.dart' show answer;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late NeteaseMusic music;
  late Json body;
  late List<Json> calls;
  setUp(() {
    calls = [];
    body = {'code': 200};
    music = NeteaseMusic(
      offline: false,
      sender: (path, data, options) async {
        calls.add({'path': path, 'data': data, 'options': options});
        return answer(body);
      },
    );
  });
  tearDown(() => music.close());

  test(
    'comments support add, reply, event thread ids and chronological cursors',
    () async {
      for (final (operation, path) in [(1, 'add'), (2, 'reply')]) {
        await music.call(NeteaseEndpoint.comment, {
          'type': 6,
          't': operation,
          'threadId': 'event',
          'content': 'memo',
          'commentId': 3,
        });
        expect(calls.last['path'], '/api/resource/comments/$path');
        expect(calls.last['data'], {
          'threadId': 'event',
          'content': 'memo',
          if (operation == 2) 'commentId': 3,
        });
      }
      for (final endpoint in [
        NeteaseEndpoint.commentLike,
        NeteaseEndpoint.resourceLike,
      ]) {
        await music.call(endpoint, {'type': 6, 'threadId': 'event', 't': 1});
        expect(calls.last['data']['threadId'], 'event');
      }
      await music.call(NeteaseEndpoint.commentNew, {
        'sortType': 3,
        'cursor': '99',
      });
      expect(calls.last['data']['cursor'], '99');
    },
  );

  test(
    'handle upstream login and cloud metadata rejection without publishing',
    () async {
      body = {'code': 502};
      expect(
        (await music.call(NeteaseEndpoint.login))['body']['msg'],
        '账号或密码错误',
      );
      await music.call(NeteaseEndpoint.loginCellphone, {'captcha': '1234'});
      expect(calls.last['data']['captcha'], '1234');
      expect(calls.last['data'].containsKey('password'), false);
      body = {'code': 400, 'msg': 'rejected'};
      final rejected = await music.call(NeteaseEndpoint.cloudUploadComplete, {
        'songId': 1,
        'resourceId': 2,
        'md5': 'sample',
        'filename': 'a.mp3',
      });
      expect(rejected['body'], {
        'code': 400,
        'msg': 'rejected',
        'detail': body,
      });
      expect(
        calls.map((entry) => entry['path']),
        isNot(contains('/api/cloud/pub/v2')),
      );
    },
  );

  test('catalog filters, playlist subscription, playback state and task parameters exercise alternate shapes', () async {
    await music.call(NeteaseEndpoint.albumSongsaleboard, {
      'type': 'year',
      'year': 2026,
    });
    expect(calls.last['data']['year'], 2026);
    await music.call(NeteaseEndpoint.artistList, {'initial': -1});
    expect(calls.last['data']['initial'], -1);
    await music.call(NeteaseEndpoint.playlistSubscribe, {
      'id': 7,
      't': 1,
      'checkToken': 'receipt',
    });
    expect(calls.last['data']['checkToken'], 'receipt');
    expect(calls.last['options']['checkToken'], 'v2');
    await music.call(NeteaseEndpoint.relayPlayStateSubmit, {
      'id': 3,
      'progress': '11',
      'playMode': 'single',
    });
    final state = jsonDecode(calls.last['data']['playStateSubmitReq']);
    expect(state['sessionId'], matches(RegExp(r'^[A-Z0-9]{12}$')));
    expect(state['progress'], 11);
    expect(state['playMode'], 'single');
    await music.call(NeteaseEndpoint.thinktankAuditResourceUpdate, {
      'taskId': 1,
      'judgement': 2,
    });
    expect(calls.last['data'], {'type': '4', 'taskId': 1, 'judgement': 2});
    expect(
      (await music.call(NeteaseEndpoint.topList, {'idx': 1}))['body']['code'],
      500,
    );
  });

  test('ad metadata extraction accepts alternate upstream representations and ignores malformed text', () async {
    for (final (fields, expected) in [
      ({'adExtMap': '{"req_id":"a"}'}, 'a'),
      (
        {
          'adExtMap': 'bad',
          'adLogId': {'requestId': 'b'},
        },
        'b',
      ),
      ({'reqId': 'c'}, 'c'),
      ({'extJson': '{"contextInfo":{"req_id":"d"}}'}, 'd'),
      ({'extJson': 'invalid'}, ''),
    ]) {
      body = {
        'code': 200,
        'ads': {'item': fields},
      };
      expect(
        (await music.call(NeteaseEndpoint.adGet))['body']['extra']['reqId'],
        expected,
      );
    }
  });
}
