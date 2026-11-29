import 'package:aonia/api/netease.dart';
import 'package:aonia/features/service.dart';
import 'package:aonia/features/social.dart';
import 'package:flutter_test/flutter_test.dart';

const viewer = {'userId': 10, 'nickname': '海盐'},
    peer = {'userId': '21', 'nickname': '潮声'};
Json ok(Json body) => {
  'status': 200,
  'body': {'code': 200, ...body},
};
Json login([Json? user]) => {
  'status': 200,
  'body': {
    'data': {'code': 200, 'profile': user},
  },
};
Json message(int id, int time, {int from = 21, String msg = '{"msg":"你好"}'}) =>
    {'id': id, 'time': time, 'fromUserId': from, 'msg': msg};
Json comment(int id, String content) => {
  'commentId': id,
  'content': content,
  'user': peer,
  'time': 11,
  'likedCount': 2,
};

void main() {
  test('profiles distinguish a guest, a denial, a mismatched ID and a malformed response', () async {
    Future<SocialUser?> me(Json reply) =>
        SocialApi((_, args) async => reply).me();
    expect((await me(login(viewer)))!.name, '海盐');
    expect(await me(login()), isNull);
    expect(await me({'status': 401}), isNull);
    expect(await me(ok({'code': 301})), isNull);
    expect(me({'status': 503}), throwsA(isA<FeatureFailure>()));
    expect(socialId('1,2'), isNull);
    expect(socialId(0), isNull);
    expect(SocialUser.parse({}), isNull);
    expect(SocialUser.parse({'id': 42})!.name, '网易云用户');
    expect(
      SocialApi((_, args) async => ok({'profile': peer})).profile('22'),
      throwsA(isA<FeatureFailure>()),
    );
    expect(
      SocialApi((_, args) async => {'status': 200, 'body': []}).profile('21'),
      throwsA(isA<FeatureFailure>()),
    );
  });
  test('people, playlists and songs use service cursors even when an invalid row is filtered', () async {
    final api = SocialApi((endpoint, args) async {
      switch (endpoint) {
        case NeteaseEndpoint.cloudsearch:
          expect(args, {
            'keywords': '潮',
            'type': 1002,
            'limit': 20,
            'offset': 5,
          });
          return ok({
            'result': {
              'userprofiles': [peer, null],
              'userprofileCount': 11,
            },
          });
        case NeteaseEndpoint.userPlaylist:
          expect(args['uid'], '10');
          return ok({
            'playlist': [
              {'id': 3, 'name': '夜航', 'trackCount': 2},
              {},
            ],
            'more': true,
          });
        case NeteaseEndpoint.playlistTrackAll:
          expect(args, {'id': '3', 'offset': 20, 'limit': 20});
          return ok({
            'songs': [
              {'id': 17, 'name': '晚风'},
              null,
            ],
          });
        default:
          throw StateError(endpoint.name);
      }
    });
    expect((await api.findUsers('  ', 0)).items, isEmpty);
    final people = await api.findUsers(' 潮 ', 5),
        lists = await api.playlists('10', 0);
    expect(people.next, 7);
    expect(people.items.single.id, '21');
    expect(lists.next, 2);
    expect(lists.items.single.count, 2);
    final songs = await api.songs('3', 20);
    expect(songs.next, isNull);
    expect(songs.items.single.id, 'cloud:17');
  });
  test('comment order and pagination handle deleted authors, empty pages and stuck cursors', () async {
    var cursor = '908', more = true;
    final args = <Json>[];
    final api = SocialApi((endpoint, parameters) async {
      expect(endpoint, NeteaseEndpoint.commentNew);
      args.add(parameters);
      return ok({
        'data': {
          'cursor': cursor,
          'hasMore': more,
          'comments': [
            comment(30, '海风'),
            {'commentId': 32, 'content': '浪花'},
            {},
            null,
          ],
        },
      });
    });
    final hot = await api.comments('17', newest: false);
    expect(hot.items, hasLength(2));
    expect(hot.items.last.author, isNull);
    expect(hot.next, 2);
    expect(args.single, {
      'id': '17',
      'type': 0,
      'sortType': 2,
      'pageNo': 1,
      'pageSize': 20,
      'cursor': '0',
    });
    final newest = await api.comments('17', newest: true);
    expect(newest.cursor, '908');
    expect(newest.next, 2);
    expect(
      (await api.comments(
        '17',
        newest: true,
        page: 2,
        cursor: newest.cursor,
      )).next,
      isNull,
    );
    expect(args.last['sortType'], 3);
    expect(args.last['cursor'], '908');
    cursor = '';
    more = false;
    expect((await api.comments('17', newest: false)).next, isNull);
  });
  test('private messages decode text and resource cards, resolve the other participant and order history', () async {
    expect(messagePreview('{"song":{"name":"晚风"}}'), '分享单曲 · 晚风');
    expect(
      messagePreview({
        'playlist': {'name': '小岛'},
      }),
      '分享歌单 · 小岛',
    );
    expect(messagePreview({'picInfo': {}}), '[图片]');
    expect(messagePreview(null), '[消息]');
    expect(messagePreview('" quoted "'), 'quoted');
    expect(messagePreview(' plain '), 'plain');
    final api = SocialApi(
      (ep, args) async => switch (ep) {
        NeteaseEndpoint.msgPrivate => ok({
          'msgs': [
            {
              'fromUser': viewer,
              'toUser': peer,
              'lastMsg': '{"msg":"确认"}',
              'newMsgCount': 2,
            },
            {'fromUser': peer, 'toUser': viewer, 'lastMsg': 'plain'},
            {'fromUser': viewer, 'toUser': viewer},
            {},
          ],
          'more': true,
        }),
        NeteaseEndpoint.msgPrivateHistory => ok({
          'msgs': [
            message(6, 600),
            message(7, 700),
            {'time': 530},
          ],
          'more': true,
        }),
        _ => throw StateError(ep.name),
      },
    );
    final inbox = await api.inbox('10', 20);
    expect(inbox.next, 24);
    expect(inbox.items.map((item) => item.peer.id), ['21', '21']);
    expect(inbox.items.first.preview, '确认');
    expect(inbox.items.first.unread, 2);
    final history = await api.history('21', 0);
    expect(history.items.map((item) => item.id), ['7', '6']);
    expect(history.next, 530);
    expect((await api.history('21', 530)).next, isNull);
    expect(
      SocialMessage.parse({'fromUser': peer, 'time': 9, 'msg': 'hi'})!.id,
      '21:9:hi',
    );
  });
  test('send is single-recipient, rejects blank text and never promotes a business failure to success', () async {
    var calls = 0;
    final api = SocialApi((ep, args) async {
      calls++;
      expect(ep, NeteaseEndpoint.sendText);
      expect(args, {'user_ids': '21', 'msg': '你好'});
      return ok({'code': 403});
    });
    for (final pair in [('21', '  '), ('21,22', '你好'), ('21', ' 你好 ')]) {
      await expectLater(
        api.send(pair.$1, pair.$2),
        throwsA(isA<FeatureFailure>()),
      );
    }
    expect(calls, 1);
  });
}
