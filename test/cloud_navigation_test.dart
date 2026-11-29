import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:flutter_test/flutter_test.dart';

import 'social_test.dart' show login, ok, viewer;
import 'support/studio_fixture.dart';
import 'widget_test.dart' show launch, keyed, tapKey;

void main() {
  testWidgets(
    'discovery, charts and account favorites request only their selected source',
    (tester) async {
      final calls = <NeteaseEndpoint>[];
      final studio = TestStudio()
        ..featureCall = (endpoint, args) async {
          calls.add(endpoint);
          return switch (endpoint) {
            NeteaseEndpoint.personalized => ok({
              'result': [
                {'id': 71, 'name': '沿岸录音', 'trackCount': 2},
              ],
            }),
            NeteaseEndpoint.toplistDetail => ok({
              'list': [
                {'id': 73, 'name': '云音乐榜', 'trackCount': 3},
              ],
            }),
            NeteaseEndpoint.loginStatus => login(viewer),
            NeteaseEndpoint.recommendResource => ok({
              'recommend': [
                {'id': 72, 'name': '每日歌单'},
              ],
            }),
            NeteaseEndpoint.recommendSongs => ok({
              'data': {
                'dailySongs': [
                  {'id': 88, 'name': '每日歌曲'},
                ],
              },
            }),
            NeteaseEndpoint.likelist => ok({
              'ids': [80],
            }),
            NeteaseEndpoint.songDetail => ok({
              'songs': [
                {'id': 80, 'name': '云上的歌'},
              ],
            }),
            _ => throw StateError(endpoint.name),
          };
        };
      await launch(tester, studio, isolateHome: false);
      expect(
        calls,
        containsAll([
          NeteaseEndpoint.loginStatus,
          NeteaseEndpoint.recommendResource,
          NeteaseEndpoint.recommendSongs,
        ]),
      );
      expect(find.text('每日歌曲'), findsOneWidget);
      expect(find.text('每日歌单'), findsOneWidget);
      calls.clear();
      await tester.ensureVisible(keyed('open-discovery'));
      await tapKey(tester, 'open-discovery');
      expect(find.text('沿岸录音'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapKey(tester, 'nav-1');
      await tapKey(tester, 'open-charts');
      expect(find.text('云音乐榜'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapKey(tester, 'open-favorites');
      expect(find.text('云上的歌'), findsOneWidget);
      expect(calls, [
        NeteaseEndpoint.personalized,
        NeteaseEndpoint.toplistDetail,
        NeteaseEndpoint.loginStatus,
        NeteaseEndpoint.likelist,
        NeteaseEndpoint.songDetail,
      ]);
    },
  );
  test('recommended playlist covers accept the official thumbnail field', () {
    final playlist = SocialPlaylist.parse({
      'id': 71,
      'picUrl': 'https://p1.music.126.net/cover.jpg',
    });
    expect(Uri.parse(playlist!.cover!).host, 'p1.music.126.net');
  });
}
