import 'dart:convert';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:flutter_test/flutter_test.dart';

import 'social_test.dart' show ok, viewer, peer;

void main() {
  test(
    'profile identity, membership and decoration use distinct fields',
    () async {
      final user = await SocialApi(
        (_, args) async => ok({
          'level': 8,
          'profile': {
            ...viewer,
            'backgroundUrl': '//p1.music.126.net/coast.jpg',
            'vipType': 11,
            'follows': 0,
            'avatarDecoration': {'url': '//p1.music.126.net/frame.png'},
            'avatarDetail': {'identityIconUrl': '//p1.music.126.net/badge.png'},
          },
        }),
      ).profile('10');
      expect(user.level, 8);
      expect(user.follows, 0);
      expect(user.followers, isNull);
      expect(user.pendant, endsWith('/frame.png'));
      expect(user.avatarBadge, endsWith('/badge.png'));
      expect(user.cover, startsWith('https://p1.music.126.net'));
      expect(user.membership?.tier, MemberTier.vip);
      final now = DateTime(2025);
      expect(
        Membership.fromVip({
          'redplus': {'expireTime': now.millisecondsSinceEpoch - 1},
        }, now),
        isNull,
      );
      expect(
        Membership.fromVip({
          'redplus': {'expireTime': now.millisecondsSinceEpoch + 1},
          'redVipLevel': 6,
        }, now)?.tier,
        MemberTier.svip,
      );
      expect(
        await SocialApi(
          (_, args) async => ok({
            'data': {'userId': '21', 'isSvip': true},
          }),
        ).membership('10'),
        isNull,
      );
      expect(
        SocialUser.parse({
          ...peer,
          'avatarDecorationUrl': 'https://untrusted.example/image.png',
        })?.pendant,
        isNull,
      );
    },
  );

  test('self notes filter by publisher, retain attribution, and advance past filtered pages', () async {
    final calls = <NeteaseEndpoint>[];
    final api = SocialApi((endpoint, args) async {
      calls.add(endpoint);
      final own = {
        'id': 7,
        'user': viewer,
        'json': jsonEncode({
          'msg': '我转发的',
          'event': {'user': peer, 'json': '{"msg":"原文"}'},
        }),
      };
      final other = {
        'id': 9,
        'user': peer,
        'json': {'msg': '好友发布'},
      };
      return ok({
        endpoint == NeteaseEndpoint.event ? 'event' : 'events': [
          if (args['lasttime'] != -1 || endpoint == NeteaseEndpoint.event) own,
          other,
          {'id': 12, 'json': 'malformed'},
        ],
        'lasttime': 30,
        'more': true,
      });
    });
    final filtered = await api.posts(-1, author: '10');
    expect(filtered.items, isEmpty);
    expect(filtered.next, 30);
    final next = await api.posts(filtered.next!, author: '10');
    expect(next.items.single.author.id, '10');
    expect(next.items.single.repost, '@潮声：原文');
    expect(next.next, isNull);
    expect((await api.posts(-1)).items, hasLength(2));
    expect(calls, [
      NeteaseEndpoint.userEvent,
      NeteaseEndpoint.userEvent,
      NeteaseEndpoint.event,
    ]);
  });

  test(
    'listening duration preserves units, real zero and unknown values',
    () async {
      Future<String?> total(Object? value) =>
          SocialApi((_, args) async => ok({'data': value})).listeningTotal();
      expect(await total({'totalMinutes': 125}), '2.08 小时');
      expect(await total({'totalDurationMs': 60000}), '0.02 小时');
      expect(await total({'totalDuration': 5400}), '1.5 小时');
      expect(
        await total({
          'totalListenTime': {'value': 3600, 'unit': 'seconds'},
        }),
        '1 小时',
      );
      expect(
        await total({
          'total': {'hour': 98, 'minute': 3},
        }),
        '98.05 小时',
      );
      expect(await total({'totalTime': 4.5, 'unit': '小时'}), '4.5 小时');
      expect(await total({'totalTimeDesc': '12小时30分钟'}), '12.5 小时');
      expect(await total({'totalSeconds': 0}), '0 小时');
      expect(await total({'totalTime': 320}), isNull);
      expect(await total({'totalMinutes': -1}), isNull);
    },
  );
}
