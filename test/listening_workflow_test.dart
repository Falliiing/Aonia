import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/features/song_wiki.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/studio/track.dart';
import 'package:aonia/ui/design.dart';
import 'package:aonia/ui/search_control.dart';
import 'package:aonia/ui/social_emoji.dart';
import 'package:aonia/ui/song_wiki_page.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'social_test.dart' show ok, login, viewer;
import 'support/studio_fixture.dart';
import 'widget_test.dart' show keyed, launch, tapKey;

class _SelectiveAudio extends TestStudio {
  final failures = <String, StudioError>{};
  @override
  Future<void> play(StudioTrack track) async {
    if (failures[track.id] case final failure?) throw failure;
    await super.play(track);
  }
}

void main() {
  test(
    'partial ID list and short pages form a continuous ordered playback queue',
    () async {
      final offsets = <int>[];
      final api = SocialApi((endpoint, args) async {
        if (endpoint == NeteaseEndpoint.playlistDetail) {
          return ok({
            'playlist': {
              'id': 4,
              'name': '歌单',
              'trackCount': 5,
              'trackIds': [
                {'id': 101},
              ],
              'tracks': [fixtureRecords.first],
            },
          });
        }
        expect(endpoint, NeteaseEndpoint.playlistTrackAll);
        final offset = args['offset'] as int;
        offsets.add(offset);
        return ok({
          'songs': [
            for (final id in [101, 102, 103, 104, 105].skip(offset).take(2))
              {'id': id, 'name': '曲目 $id'},
          ],
        });
      });
      final tracks = (await api.openPlaylist(
        const SocialPlaylist('4', '', null, 0),
      )).tracks;
      final backend = _SelectiveAudio(), studio = StudioController(backend);
      addTearDown(studio.dispose);
      expect(offsets, [0, 2, 4]);
      await studio.play(tracks[1], tracks);
      backend.output.phases.add(PlaybackPhase.completed);
      await Future<void>.delayed(Duration.zero);
      expect(studio.current?.remoteId, '103');
      backend.failures['cloud:104'] = const UnavailableTrack();
      backend.output.phases.add(PlaybackPhase.completed);
      await Future<void>.delayed(Duration.zero);
      expect(studio.current?.remoteId, '105');
      await studio.toggle(tracks.last, [tracks.last, tracks.first]);
      expect(studio.queue.map((item) => item.remoteId), ['105', '101']);
      await studio.toggle(tracks.last, studio.queue);
      backend.failures['cloud:101'] = const StudioError('网络断开');
      backend.output.phases.add(PlaybackPhase.completed);
      await Future<void>.delayed(Duration.zero);
      expect(studio.notice, '网络断开');
      expect(studio.current?.remoteId, '105');
    },
  );

  test(
    'bracketed emoji are presentation-only and insertion honors selection',
    () {
      expect(displayEmoji('晚安[晕]🎵[未收录][爱心]'), '晚安😵🎵[未收录]❤️');
      final input = TextEditingController(text: '左右末')
        ..selection = const TextSelection(baseOffset: 1, extentOffset: 2);
      insertEmoji(input, '😄');
      expect(input.text, '左😄末');
      expect(input.selection.extentOffset, 3);
      input.dispose();
    },
  );

  testWidgets(
    'search trigger springs open, clears and can be reopened with Enter',
    (tester) async {
      final changes = <String>[];
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: SizedBox(
              width: 280,
              child: SearchControl(
                id: 'spring',
                hint: '搜索',
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      );
      expect(keyed('spring'), findsNothing);
      await tester.tap(keyed('spring-open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 55));
      final clip = find
          .ancestor(of: keyed('spring'), matching: find.byType(Container))
          .first;
      final partial = tester.getSize(clip).width;
      await tester.pumpAndSettle();
      expect(partial, inExclusiveRange(44, tester.getSize(clip).width));
      await tester.enterText(keyed('spring'), '海');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(keyed('spring'), findsNothing);
      expect(changes, ['海', '']);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(
        tester.widget<GlassInput>(keyed('spring')).focusNode!.hasFocus,
        isTrue,
      );
    },
  );

  testWidgets(
    'a note can attach, replace or remove a song; failed send keeps the attachment',
    (tester) async {
      final writes = <Json>[];
      final backend = TestStudio()..remoteSearch = (_) async => fixtureTracks;
      backend.featureCall = (endpoint, args) async {
        if (endpoint == NeteaseEndpoint.shareResource) {
          writes.add(args);
          return ok(writes.length == 1 ? {'code': 503, 'message': '发送失败'} : {});
        }
        return endpoint == NeteaseEndpoint.loginStatus
            ? login(viewer)
            : fixtureDiscovery(endpoint, args);
      };
      await launch(tester, backend, isolateHome: false);
      await tapKey(tester, 'track-cloud:101');
      await tapKey(tester, 'nav-2');
      await tapKey(tester, 'segment-朋友圈');
      await tapKey(tester, 'compose-feed-note');
      await tapKey(tester, 'note-pick-song');
      await tapKey(tester, 'attach-cloud:101');
      await tapKey(tester, 'note-remove-song');
      expect(tester.widget<ActionPill>(keyed('social-send')).onTap, isNull);
      await tapKey(tester, 'note-pick-song');
      await tapKey(tester, 'note-song-search-open');
      await tester.enterText(keyed('note-song-search'), '岛屿');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      await tapKey(tester, 'attach-cloud:102');
      await tapKey(tester, 'note-pick-song');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(EmojiButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('😵'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<GlassInput>(keyed('social-draft')).controller!.text,
        '😵',
      );
      await tapKey(tester, 'social-send');
      expect(keyed('note-remove-song'), findsOneWidget);
      expect(find.text('发送失败'), findsOneWidget);
      await tapKey(tester, 'social-send');
      expect(keyed('social-draft'), findsNothing);
      expect(
        writes,
        List.filled(2, {'type': 'song', 'id': '102', 'msg': '😵'}),
      );
    },
  );

  testWidgets(
    'encyclopedia handles error/retry, distinguishes facts from recommendations',
    (tester) async {
      final blocks = {
        'blocks': [
          {'code': 'SONG_PLAY_ABOUT_SIMILAR_SONG', 'creatives': []},
          {
            'code': 'SONG_PLAY_ABOUT_SONG_BASIC',
            'creatives': [
              {
                'uiElement': {
                  'mainTitle': {'title': 'BPM'},
                  'textLinks': [
                    {'text': '69'},
                  ],
                },
              },
              {
                'uiElement': {
                  'mainTitle': {'title': '曲风'},
                },
                'resources': [
                  {
                    'uiElement': {
                      'mainTitle': {'title': '华语流行'},
                    },
                  },
                ],
              },
            ],
          },
        ],
      };
      expect(parseSongWiki(null), isEmpty);
      expect(
        parseSongWiki({
          'blocks': ['bad', {}],
        }),
        isEmpty,
      );
      var counter = 0;
      await tester.pumpWidget(
        CupertinoApp(
          home: SongWikiPage(
            song: fixtureTracks.first,
            call: (endpoint, args) async {
              expect(endpoint, NeteaseEndpoint.songWikiSummary);
              expect(args['id'], '101');
              return ++counter == 1
                  ? ok({'code': 503, 'message': '读取失败'})
                  : ok({'data': blocks});
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(find.text('69'), findsOneWidget);
      expect(find.text('华语流行'), findsOneWidget);
      await tester.pumpWidget(
        CupertinoApp(
          home: SongWikiPage(
            key: const ValueKey('empty'),
            song: fixtureTracks.last,
            call: (_, _) async => ok({'data': {}}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('网易云暂未收录这首歌的百科'), findsOneWidget);
    },
  );
}
