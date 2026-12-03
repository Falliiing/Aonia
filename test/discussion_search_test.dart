import 'dart:async';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/ui/design.dart';
import 'package:aonia/ui/profile_card.dart';
import 'package:aonia/ui/sheets.dart';
import 'package:aonia/ui/social_post.dart';
import 'package:aonia/ui/song_comments.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'social_test.dart' show comment, ok, peer;
import 'support/studio_fixture.dart';
import 'widget_test.dart' show keyed, tapKey;

void main() {
  testWidgets(
    'one query yields three filters; the artist result opens a musician, not a user',
    (tester) async {
      final songs = Completer<List<Never>>();
      final backend = TestStudio()..remoteSearch = (_) => songs.future;
      final requested = <Object?>[];
      backend.featureCall = (endpoint, args) async {
        if (endpoint != NeteaseEndpoint.cloudsearch) return ok({});
        requested.add(args['type']);
        return ok({
          'result': args['type'] == 100
              ? {
                  'artists': [
                    {'id': 42, 'name': '乐手'},
                  ],
                }
              : {
                  'userprofiles': [peer],
                },
        });
      };
      final studio = StudioController(backend);
      addTearDown(studio.dispose);
      await tester.pumpWidget(CupertinoApp(home: SearchPage(studio: studio)));
      await tester.pumpAndSettle();
      expect(keyed('segment-歌手'), findsNothing);
      await tester.enterText(keyed('search-input'), '乐手');
      expect(requested, isEmpty);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      songs.complete([]);
      await tester.pumpAndSettle();
      await tapKey(tester, 'segment-用户');
      expect(keyed('person-21'), findsOneWidget);
      await tapKey(tester, 'segment-歌曲');
      expect(find.text('没有找到歌曲'), findsOneWidget);
      await tapKey(tester, 'segment-歌手');
      expect(
        tester.widget<GlassInput>(keyed('search-input')).controller!.text,
        '乐手',
      );
      await tapKey(tester, 'artist-42');
      expect(find.text('音乐人主页'), findsOneWidget);
      expect(requested, unorderedEquals([100, 1002]));
    },
  );

  testWidgets(
    'post hearts acknowledge once and update both the detail and the feed',
    (tester) async {
      final post = SocialPost.parse({
        'id': 7,
        'user': peer,
        'json': {'msg': '晚间动态'},
        'info': {'likedCount': 3},
      })!;
      final writes = <Json>[], results = <Completer<Json>>[];
      final backend = TestStudio()
        ..featureCall = (endpoint, args) async {
          if (endpoint != NeteaseEndpoint.resourceLike) return ok({});
          writes.add(args);
          final result = Completer<Json>();
          results.add(result);
          return result.future;
        };
      final studio = StudioController(backend);
      addTearDown(studio.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: SingleChildScrollView(child: PostRow(post, studio: studio)),
        ),
      );
      await tester.pumpAndSettle();
      final heart = keyed('post-like-7');
      await tester.tap(heart);
      await tester.tap(heart);
      await tester.pump();
      expect(writes.single, {
        'type': 6,
        'id': '7',
        'threadId': 'A_EV_2_7_21',
        't': 1,
      });
      expect(find.text('3'), findsOneWidget);
      results.single.complete(ok({}));
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);
      await tester.tap(find.text('晚间动态'));
      await tester.pumpAndSettle();
      expect(find.text('动态详情'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      await tester.tap(heart);
      results.last.complete(ok({'code': 403}));
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);
      await tester.tap(heart);
      results.last.complete(ok({}));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
      expect(writes.last['t'], 0);
    },
  );

  testWidgets(
    'floor replies are lazy, deduplicated, cached on collapse, and address the selected child',
    (tester) async {
      final cursors = <Object?>[], sent = <Json>[];
      final backend = TestStudio()
        ..featureCall = (endpoint, args) async {
          switch (endpoint) {
            case NeteaseEndpoint.commentNew:
              return ok({
                'data': {
                  'comments': [
                    {
                      ...comment(8, '楼主'),
                      'showFloorComment': {'replyCount': 2},
                    },
                  ],
                },
              });
            case NeteaseEndpoint.commentFloor:
              expect(args['parentCommentId'], '8');
              expect(args['id'], '101');
              cursors.add(args['time']);
              return ok({
                'data': {
                  'comments': [
                    comment(9, '一楼'),
                    if (cursors.length > 1) comment(10, '二楼'),
                  ],
                  'hasMore': true,
                  'time': 100,
                },
              });
            case NeteaseEndpoint.commentReply:
              sent.add(args);
              return ok({});
            default:
              return ok({});
          }
        };
      final studio = StudioController(backend);
      addTearDown(studio.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: SongCommentsPage(studio: studio, song: fixtureTracks.first),
        ),
      );
      await tester.pumpAndSettle();
      expect(cursors, isEmpty);
      await tapKey(tester, 'floor-8');
      expect(find.text('一楼'), findsOneWidget);
      await tapKey(tester, 'floor-8');
      expect(find.text('一楼'), findsNothing);
      await tapKey(tester, 'floor-8');
      expect(cursors, [-1]);
      await tester.ensureVisible(find.text('更多回复'));
      await tester.tap(find.text('更多回复'));
      await tester.pumpAndSettle();
      expect(cursors, [-1, '100']);
      expect(find.text('一楼'), findsOneWidget);
      expect(find.text('更多回复'), findsNothing);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
      await tester.pumpAndSettle();
      expect(keyed('reply-10').hitTestable(), findsOneWidget);
      await tapKey(tester, 'reply-10');
      expect(find.text('回复 潮声'), findsOneWidget);
      await tester.enterText(keyed('comment-draft'), '回复二楼');
      await tester.pump();
      await tapKey(tester, 'comment-send');
      expect(sent.single['cid'], '10');
    },
  );

  testWidgets(
    'a stock cover falls back to the avatar within the profile banner',
    (tester) async {
      const stock = 'https://p3.music.126.net/a/109951162868128395.jpg';
      await tester.pumpWidget(
        const CupertinoApp(
          home: Center(
            child: ProfileCard(
              user: SocialUser(
                '7',
                '听众',
                avatar: 'https://p3.music.126.net/a/avatar.jpg',
                cover: stock,
              ),
              onArchive: null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(keyed('profile-cover-$stock'), findsNothing);
      final avatar = keyed('profile-avatar-cover');
      final banner = keyed('profile-banner');
      expect(avatar, findsOneWidget);
      expect(tester.getRect(avatar), tester.getRect(banner));
      expect(
        tester.getTopLeft(find.text('听众')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(banner).dy),
      );
    },
  );
}
