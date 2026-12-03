import 'dart:async';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/studio/lyrics.dart';
import 'package:aonia/studio/recent_history.dart';
import 'package:aonia/studio/playback_memory.dart';
import 'package:aonia/studio/system_playback.dart';
import 'package:aonia/studio/track.dart';
import 'package:aonia/ui/lyric_view.dart';
import 'package:aonia/ui/profile_card.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';

import 'social_test.dart' show login, ok, viewer;
import 'support/studio_fixture.dart';
import 'widget_test.dart' show keyed, launch, tapKey;

class _Frames implements SystemTransport {
  final frames = <MediaFrame>[];
  @override
  void publish(MediaFrame frame) => frames.add(frame);
}

class _StalledAudio extends TestAudio implements PlaybackPositionProbe {
  var resets = 0;
  var time = const Duration(seconds: 17);
  @override
  Future<void> resetDecoder() async {
    resets++;
  }

  @override
  Future<Duration?> decoderPosition() async {
    if (resets != 0) time += const Duration(milliseconds: 350);
    return time;
  }
}

class _StalledStudio extends TestStudio {
  final decoder = _StalledAudio();
  @override
  _StalledAudio get output => decoder;
}

class _DelayedNextStudio extends TestStudio {
  final nextRequested = Completer<void>();
  final nextAvailable = Completer<void>();
  @override
  Future<void> play(StudioTrack track) async {
    if (track == fixtureTracks[1]) {
      nextRequested.complete();
      await nextAvailable.future;
    }
    await super.play(track);
  }
}

class _PreparingStudio extends TestStudio {
  final pending = Completer<void>();
  final started = Completer<void>();

  @override
  Future<void> play(StudioTrack track) async {
    started.complete();
    await pending.future;
    await super.play(track);
  }
}

void main() {
  for (final fail in [false, true]) {
    test(
      'Android takes foreground before a slow first source (fail: $fail)',
      () async {
        final backend = _PreparingStudio();
        final studio = StudioController(backend);
        final handler = AndroidTransport()..studio = studio;
        final bridge = SystemPlayback(studio, handler);
        addTearDown(() {
          bridge.dispose();
          studio.dispose();
        });
        final track = fixtureTracks.first;
        final playing = studio.play(track, fixtureTracks);
        await backend.started.future;
        expect(handler.mediaItem.value?.id, track.id);
        expect(handler.playbackState.value.playing, isTrue);
        expect(
          handler.playbackState.value.processingState,
          AudioProcessingState.loading,
        );
        expect(studio.playing, isFalse);

        backend.denyPlayback = fail;
        backend.pending.complete();
        await playing;
        expect(handler.playbackState.value.playing, !fail);
        expect(handler.mediaItem.value?.id, fail ? null : track.id);
        expect(
          handler.playbackState.value.processingState,
          fail ? AudioProcessingState.idle : AudioProcessingState.ready,
        );
      },
    );
  }

  test(
    'media playback survives UI reattachment and a delayed natural advance',
    () async {
      final backend = _DelayedNextStudio();
      final studio = StudioController(backend);
      final handler = AndroidTransport()..studio = studio;
      final bridge = SystemPlayback(studio, handler);
      final first = fixtureTracks.first;
      addTearDown(() {
        bridge.dispose();
        studio.dispose();
      });
      await studio.initialize();
      var updates = 0;
      void page() => updates++;
      studio.addListener(page);
      await studio.play(first, fixtureTracks.take(2).toList());
      studio.removeListener(page);
      final before = updates;
      await handler
          .play(); // A redundant media play request must not reload the output.
      backend.output.positions.add(const Duration(seconds: 17));
      expect(updates, before);
      expect(handler.playbackState.value.playing, isTrue);
      backend.output.phases.add(PlaybackPhase.completed);
      await backend.nextRequested.future;
      expect(handler.playbackState.value.playing, isTrue);
      expect(handler.mediaItem.value?.id, first.id);
      final advanced = Completer<void>();
      void resumed() {
        page();
        if (studio.current == fixtureTracks[1] && !advanced.isCompleted) {
          advanced.complete();
        }
      }

      studio.addListener(resumed);
      backend.nextAvailable.complete();
      await advanced.future;
      studio.removeListener(resumed);
      expect(backend.played, [first.id, fixtureTracks[1].id]);
      expect(backend.output.calls, isNot(contains('pause')));
      expect(handler.mediaItem.value?.id, fixtureTracks[1].id);
      expect(handler.playbackState.value.playing, isTrue);
      backend.output.phases.add(PlaybackPhase.completed);
      await Future<void>.delayed(Duration.zero);
      expect(handler.playbackState.value.playing, isFalse);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.completed,
      );
    },
  );

  testWidgets(
    'a stalled Android notification resume rebuilds the decoder once; pause cancels the probe',
    (tester) async {
      final backend = _StalledStudio();
      final studio = StudioController(backend);
      final handler = AndroidTransport(
        probeInterval: const Duration(milliseconds: 100),
      )..studio = studio;
      final bridge = SystemPlayback(studio, handler);
      addTearDown(() {
        bridge.dispose();
        studio.dispose();
      });
      final track = fixtureTracks.first;
      await studio.play(track, fixtureTracks);
      await handler.pause();
      backend.output.positions.add(const Duration(seconds: 17));
      await handler.play();
      await handler.pause();
      await tester.pump(const Duration(milliseconds: 200));
      expect(backend.output.resets, 0);
      expect(
        (await handler.getChildren(AudioService.browsableRootId)).single.id,
        track.id,
      );
      expect((await handler.getMediaItem(track.id))?.id, track.id);
      await handler.playFromMediaId(AudioService.recentRootId);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      await tester.pump(const Duration(milliseconds: 110));
      expect(backend.output.resets, 1);
      expect(backend.played, [track.id, track.id]);
      expect(backend.output.calls, contains('seek:17000'));
      expect(studio.queue, fixtureTracks);
      expect(handler.playbackState.value.playing, isTrue);
    },
  );
  test('known stock cover never wins over a genuine URL, ID or outer profile field', () {
    const stock =
        'https://p1.music.126.net/a/109951162868128395.jpg?param=128y128';
    const real = 'https://p4.music.126.net/b/109951162868128396.jpg';
    final input = {
      'userId': 10,
      'backgroundUrl': stock,
      'backgroundImgIdStr': '109951162868128395',
    };
    expect(profileBackground(input), isNull);
    expect(profileBackground({...input, 'backgroundImageUrl': real}), real);
    expect(
      profileBackground({...input, 'backgroundImgId': 789}),
      endsWith('/789.jpg'),
    );
    expect(
      SocialUser.parse(input, detail: {'backgroundUrl': real})!.cover,
      real,
    );
  });

  testWidgets(
    'a profile without a published cover has a deliberate ambient background',
    (tester) async {
      await tester.pumpWidget(
        const CupertinoApp(
          home: Center(
            child: ProfileCard(user: SocialUser('10', '海盐'), onArchive: null),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(keyed('profile-ambient-background'), findsOneWidget);
    },
  );

  test('hidden history persists for one account and a newer upstream play is visible', () async {
    final root = await Directory.systemTemp.createTemp('aonia-history-');
    addTearDown(() => root.delete(recursive: true));
    final rows = [for (final track in fixtureTracks) HeardTrack(track, 100)];
    final history = RecentHistory(root);
    await Future.wait([
      history.remove('10', rows.first),
      history.remove('10', rows.last),
    ]);
    final restored = RecentHistory(root);
    expect(await restored.visible('10', rows), [rows[1]]);
    expect(await restored.visible('21', rows), rows);
    final replay = HeardTrack(rows.first.track, 101);
    expect(await restored.visible('10', [replay, ...rows]), [replay, rows[1]]);
  });

  test(
    'Android resumption serves the saved song, and unplug is pause-only',
    () async {
      final root = await Directory.systemTemp.createTemp('aonia-resume-');
      final backend = TestStudio(), memory = PlaybackMemory(root);
      final track = fixtureTracks[1], position = const Duration(seconds: 17);
      await memory.write(
        fixtureTracks,
        track,
        position,
        QueueMode.sequential,
        false,
      );
      final studio = StudioController(backend, memory: memory);
      final handler = AndroidTransport()..studio = studio;
      final noisy = StreamController<void>.broadcast(sync: true);
      await studio.initialize();
      final bridge = SystemPlayback(studio, handler, noisyRoutes: noisy.stream);
      addTearDown(() async {
        bridge.dispose();
        await noisy.close();
        studio.dispose();
        await studio.flush();
        await root.delete(recursive: true);
      });
      expect(handler.mediaItem.value, isNull);
      final recent = (await handler.getChildren(AudioService.recentRootId))
          .single;
      expect(recent.id, track.id);
      await handler.playFromMediaId('unknown');
      expect(backend.played, isEmpty);
      await handler.playFromMediaId(recent.id);
      expect(backend.played, [track.id]);
      expect(backend.output.calls, contains('seek:17000'));
      expect(handler.playbackState.value.playing, isTrue);
      noisy.add(null);
      noisy.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(
        backend.output.calls.where((entry) => entry == 'pause'),
        hasLength(1),
      );
      expect(handler.playbackState.value.playing, isFalse);
      await handler.playMediaItem(recent);
      expect(backend.played, [track.id]);
      expect(backend.output.calls.last, 'resume');
      expect(handler.playbackState.value.playing, isTrue);
    },
  );

  test(
    'system media shares transport and ignores late art from the previous song',
    () async {
      final firstArt = Completer<Uri?>(), nextArt = Completer<Uri?>();
      final backend = TestStudio()
        ..readArt = (song, _) =>
            song == fixtureTracks.first ? firstArt.future : nextArt.future;
      final studio = StudioController(backend), recorder = _Frames();
      final bridge = SystemPlayback(studio, recorder);
      final handler = AndroidTransport()..studio = studio;
      addTearDown(() {
        bridge.dispose();
        studio.dispose();
      });
      await studio.initialize();
      await studio.play(fixtureTracks.first, fixtureTracks);
      handler.publish(recorder.frames.last);
      expect(handler.mediaItem.value?.duration, fixtureTracks.first.duration);
      expect(
        handler.playbackState.value.controls.map((control) => control.action),
        [MediaAction.skipToPrevious, MediaAction.pause, MediaAction.skipToNext],
      );
      await handler.skipToNext();
      nextArt.complete(Uri.file('/second.jpg'));
      await Future<void>.delayed(Duration.zero);
      firstArt.complete(Uri.file('/first.jpg'));
      await Future<void>.delayed(Duration.zero);
      expect(recorder.frames.last.art?.path, '/second.jpg');
      expect(recorder.frames.last.id, fixtureTracks[1].id);
      await handler.pause();
      await handler.pause();
      expect(
        backend.output.calls.where((event) => event == 'pause'),
        hasLength(1),
      );
      await handler.seek(const Duration(seconds: 12));
      handler.publish(recorder.frames.last);
      expect(
        handler.playbackState.value.updatePosition,
        const Duration(seconds: 12),
      );
      expect(handler.playbackState.value.playing, false);
      await handler.play();
      expect(studio.playing, true);
    },
  );

  testWidgets(
    'current lyric moves left and grows without changing row layout or adding a scrollbar',
    (tester) async {
      const lines = [
        LyricLine(Duration.zero, '第一行'),
        LyricLine(Duration(seconds: 3), '第二行'),
      ];
      Widget view(int active) => CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 420,
            height: 300,
            child: SyncedLyrics(lines: lines, active: active, onSeek: (_) {}),
          ),
        ),
      );
      await tester.pumpWidget(view(0));
      await tester.pumpAndSettle();
      final first = find.text('第一行');
      final activeLeft = tester.getTopLeft(first).dx,
          activeSize = tester.getRect(first).height;
      final rowHeight = tester.getSize(keyed('lyric-0')).height;
      await tester.pumpWidget(view(1));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(first).dx, greaterThan(activeLeft + 5));
      expect(tester.getRect(first).height, lessThan(activeSize));
      expect(tester.getSize(keyed('lyric-0')).height, rowHeight);
      expect(
        find.descendant(
          of: find.byType(SyncedLyrics),
          matching: find.byType(CupertinoScrollbar),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'history menu removes locally; playlist menu confirms and only changes owned list',
    (tester) async {
      final writes = <Json>[];
      final backend = TestStudio()
        ..featureCall = (endpoint, args) async {
          if (endpoint == NeteaseEndpoint.playlistTracks) writes.add(args);
          return switch (endpoint) {
            NeteaseEndpoint.loginStatus => login(viewer),
            NeteaseEndpoint.recordRecentSong => ok({
              'data': {
                'list': [
                  {'data': fixtureRecords.first, 'playTime': 123},
                ],
              },
            }),
            NeteaseEndpoint.userPlaylist => ok({
              'playlist': [
                {'id': 8, 'name': '自建', 'userId': 10},
                {'id': 9, 'name': '收藏', 'userId': 21},
              ],
            }),
            NeteaseEndpoint.playlistDetail => ok({
              'playlist': {
                'id': args['id'],
                'name': '歌单',
                'userId': args['id'] == '8' ? 10 : 21,
                'tracks': fixtureRecords,
              },
            }),
            _ => fixtureDiscovery(endpoint, args),
          };
        };
      await launch(
        tester,
        backend,
        size: const Size(1180, 800),
        isolateHome: false,
      );
      Future<void> menu() async {
        await tester.tap(
          keyed('track-cloud:101'),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
      }

      Future<void> choose(String text) async {
        await tester.tap(find.text(text).hitTestable().last);
        await tester.pumpAndSettle();
      }

      await tapKey(tester, 'nav-3');
      await menu();
      expect(find.text('从此歌单移除'), findsNothing);
      await choose('删除播放记录');
      await choose('删除记录');
      expect(keyed('track-cloud:101'), findsNothing);
      expect(writes, isEmpty);
      await tapKey(tester, 'sidebar-list-9');
      await menu();
      expect(find.text('从此歌单移除'), findsNothing);
      expect(find.text('删除播放记录'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapKey(tester, 'sidebar-list-8');
      await menu();
      await choose('从此歌单移除');
      await choose('取消');
      expect(writes, isEmpty);
      await menu();
      await choose('从此歌单移除');
      await tapKey(tester, 'feature-confirm');
      expect(writes, [
        {'pid': '8', 'op': 'del', 'tracks': '101'},
      ]);
    },
  );
}
