import 'dart:async';

import 'package:aonia/main.dart';
import 'package:aonia/studio/track.dart';
import 'package:aonia/ui/design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/gestures.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import 'support/studio_fixture.dart';

Finder keyed(String id) => find.byKey(ValueKey(id));
Future<void> tapKey(WidgetTester tester, String id) async {
  await tester.tap(keyed(id));
  await tester.pumpAndSettle();
}

Future<void> launch(
  WidgetTester tester,
  TestStudio studio, {
  Size size = const Size(390, 844),
  bool reduced = false,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: size,
        disableAnimations: reduced,
        textScaler: TextScaler.linear(scale),
      ),
      child: AoniaApp(connect: () async => studio),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'portrait artwork still covers wide cards during and after its fade',
    (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: SizedBox(
              width: 600,
              height: 180,
              child: Builder(
                builder: (context) => artworkFrame(
                  context,
                  const SizedBox(
                    key: ValueKey('photo-pixels'),
                    width: 90,
                    height: 160,
                  ),
                  0,
                  false,
                  const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(keyed('photo-pixels')), const Size(600, 180));
    },
  );
  testWidgets(
    'shared button hover fades in and out and an outgoing overlay yields input',
    (tester) async {
      final focus = FocusManager.instance,
          strategy = FocusManager.instance.highlightStrategy;
      focus.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      addTearDown(() => focus.highlightStrategy = strategy);
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: ValueListenableBuilder<bool>(
              valueListenable: visible,
              builder: (context, shown, _) => reveal(
                context,
                !shown
                    ? null
                    : SpringTap(
                        key: const ValueKey('test-hover'),
                        label: '选择',
                        hint: false,
                        onTap: () => visible.value = false,
                        child: const SizedBox(
                          width: 120,
                          height: 48,
                          child: Center(child: Text('选择')),
                        ),
                      ),
              ),
            ),
          ),
        ),
      );
      final button = keyed('test-hover');
      await tester.pumpAndSettle();
      double highlight() {
        final decoration =
            tester
                    .widgetList<DecoratedBox>(
                      find.descendant(
                        of: button,
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .firstWhere(
                      (box) => box.position == DecorationPosition.foreground,
                    )
                    .decoration
                as BoxDecoration;
        return decoration.color!.a;
      }

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(button));
      await tester.pump();
      expect(highlight(), 0);
      await tester.pump(const Duration(milliseconds: 110));
      final middle = highlight();
      expect(middle, inExclusiveRange(.012, .045));
      await mouse.moveTo(Offset.zero);
      await tester.pump();
      expect(highlight(), closeTo(middle, .003));
      await tester.pump(const Duration(milliseconds: 100));
      expect(highlight(), inExclusiveRange(0, middle));
      await mouse.removePointer();
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(button, findsOneWidget);
      expect(button.hitTestable(), findsNothing);
      expect(
        tester
            .widgetList<SizeTransition>(find.byType(SizeTransition))
            .any(
              (transition) =>
                  transition.sizeFactor.value > 0 &&
                  transition.sizeFactor.value < 1,
            ),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(button, findsNothing);
    },
  );
  testWidgets(
    'a cancelled droplet drag stays on the current page and a later swipe can still select',
    (tester) async {
      final studio = TestStudio();
      await launch(tester, studio);
      final start = tester.getCenter(keyed('nav-0'));
      final cancelled = await tester.startGesture(start);
      await cancelled.moveBy(const Offset(150, 0));
      await tester.pump();
      expect(find.text('Tidal Forms'), findsOneWidget);
      await cancelled.cancel();
      await tester.pumpAndSettle();
      expect(find.text('Tidal Forms'), findsOneWidget);
      final swipe = await tester.startGesture(start);
      await swipe.moveBy(const Offset(160, 0));
      await tester.pump();
      await swipe.up();
      await tester.pumpAndSettle();
      expect(find.text('朋友圈'), findsOneWidget);
    },
  );
  testWidgets(
    'offline browsing, favorite, import and local search never initiate a cloud request',
    (tester) async {
      final studio = TestStudio()
        ..imports = [
          const StudioTrack(
            id: 'local:1',
            title: '玻璃海岸',
            artist: '岛屿',
            origin: TrackOrigin.local,
          ),
        ];
      await launch(tester, studio);
      expect(find.text('Aonia'), findsOneWidget);
      expect(find.text('Tidal Forms'), findsOneWidget);
      await tapKey(tester, 'next-sleeve');
      expect(find.text('Dune Drift'), findsOneWidget);
      await tapKey(tester, 'heart-session:tidal');
      await tapKey(tester, 'nav-1');
      await tapKey(tester, 'open-favorites');
      expect(find.text('潮汐之间'), findsOneWidget);
      await tapKey(tester, 'heart-session:tidal');
      expect(find.text('还没有喜欢的歌曲'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapKey(tester, 'nav-0');
      await tester.ensureVisible(keyed('open-library'));
      await tapKey(tester, 'open-library');
      expect(find.text('还没有本地音乐'), findsOneWidget);
      await tapKey(tester, 'library-import');
      expect(find.text('玻璃海岸'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapKey(tester, 'search');
      await tester.enterText(keyed('search-input'), '岛屿');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('track-local:1')).hitTestable(),
        findsOneWidget,
      );
      await tester.enterText(keyed('search-input'), '不存在');
      await tester.pumpAndSettle();
      expect(find.text('没有找到歌曲'), findsOneWidget);
      expect(studio.terms, isEmpty);
    },
  );

  testWidgets(
    'mini player opens controls, can pause, seek, inspect lyrics and select another track',
    (tester) async {
      final studio = TestStudio();
      await launch(tester, studio);
      await tapKey(tester, 'feature-play');
      expect(studio.played, [sessions.first.id]);
      await tapKey(tester, 'open-player');
      expect(find.text('正在播放'), findsOneWidget);
      await tapKey(tester, 'sheet-play');
      expect(studio.output.calls.last, 'pause');
      await tapKey(tester, 'sheet-play');
      expect(studio.output.calls.last, 'resume');
      await tester.drag(keyed('playback-track'), const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(studio.output.calls.last, startsWith('seek:'));
      await tester.tap(find.text('歌词'));
      await tester.pumpAndSettle();
      expect(find.text('纯音乐'), findsOneWidget);
      await tester.tap(find.text('队列'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('track-session:clouds').hitTestable().last);
      await tester.pumpAndSettle();
      expect(studio.played.last, sessions.last.id);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(keyed('open-player'), findsOneWidget);
    },
  );

  testWidgets(
    'online requires an explicit submit; stale, empty and failed requests do not replace a newer search',
    (tester) async {
      final first = Completer<List<StudioTrack>>();
      final studio = TestStudio()
        ..remoteSearch = (term) async {
          if (term == 'A') return first.future;
          if (term == 'B') throw StateError('offline');
          return [sessions.last];
        };
      await launch(tester, studio);
      await tapKey(tester, 'search');
      await tester.tap(find.text('网易云'));
      await tester.enterText(keyed('search-input'), 'A');
      await tester.pump();
      expect(studio.terms, isEmpty);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.enterText(keyed('search-input'), 'B');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('搜索失败，请重试'), findsOneWidget);
      await tester.enterText(keyed('search-input'), 'C');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      first.complete([]);
      await tester.pumpAndSettle();
      expect(keyed('track-session:clouds').hitTestable(), findsOneWidget);
      expect(studio.terms, ['A', 'B', 'C']);
    },
  );

  testWidgets('reduced motion, narrow layout and large text remain usable', (
    tester,
  ) async {
    final studio = TestStudio();
    await launch(
      tester,
      studio,
      size: const Size(320, 568),
      reduced: true,
      scale: 1.7,
    );
    expect(quiet(tester.element(keyed('nav-1'))), true);
    final gesture = await tester.startGesture(
      tester.getCenter(keyed('feature-play')),
    );
    await tester.pump(const Duration(milliseconds: 65));
    expect(
      tester
          .widget<ScaleTransition>(
            find
                .descendant(
                  of: keyed('feature-play'),
                  matching: find.byType(ScaleTransition),
                )
                .first,
          )
          .scale
          .value,
      1,
    );
    await gesture.cancel();
    await tester.tap(keyed('nav-1'));
    await tester.pump();
    await tester.pump();
    expect(find.text('排行榜'), findsOneWidget);
    await tapKey(tester, 'nav-0');
    await tapKey(tester, 'feature-play');
    await tapKey(tester, 'open-player');
    expect(find.text('正在播放'), findsOneWidget);
  });

  testWidgets(
    'touch feedback starts on contact, can reverse before settling and cancels without playing',
    (tester) async {
      final studio = TestStudio();
      await launch(tester, studio);
      final button = keyed('feature-play');
      double scale() => tester
          .widget<ScaleTransition>(
            find
                .descendant(of: button, matching: find.byType(ScaleTransition))
                .first,
          )
          .scale
          .value;
      final gesture = await tester.startGesture(tester.getCenter(button));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      final pressed = scale();
      expect(pressed, inExclusiveRange(.97, 1));
      await gesture.cancel();
      expect(scale(), closeTo(pressed, .001));
      await tester.pumpAndSettle();
      expect(scale(), 1);
      expect(studio.played, isEmpty);
    },
  );

  testWidgets(
    'last favorite closes its gap while the empty state appears; leaving in flight is safe',
    (tester) async {
      final studio = TestStudio()..saved = [sessions.first];
      await launch(tester, studio);
      await tapKey(tester, 'nav-1');
      await tapKey(tester, 'open-favorites');
      await tester.tap(keyed('heart-session:tidal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 55));
      for (final item in [find.text('潮汐之间'), find.text('还没有喜欢的歌曲')]) {
        final transitions = tester.widgetList<SizeTransition>(
          find.ancestor(of: item, matching: find.byType(SizeTransition)),
        );
        expect(
          transitions.map((transition) => transition.sizeFactor.value),
          contains(inExclusiveRange(0.0, 1.0)),
        );
      }
      expect(keyed('heart-session:tidal').hitTestable(), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pumpAndSettle();
      await tapKey(tester, 'nav-0');
      expect(find.text('Tidal Forms'), findsOneWidget);
      expect(studio.saved, isEmpty);
    },
  );

  testWidgets(
    'lyric loading, error, retry and lines crossfade without exposing the outgoing action',
    (tester) async {
      var request = Completer<String>();
      final studio = TestStudio()..readLyrics = (_) => request.future;
      await launch(tester, studio);
      await tapKey(tester, 'feature-play');
      await tapKey(tester, 'open-player');
      await tester.tap(find.text('歌词'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(keyed('lyrics-loading'), findsOneWidget);
      request.completeError(StateError('network unavailable'));
      await tester.pumpAndSettle();
      expect(keyed('lyrics-error'), findsOneWidget);
      request = Completer<String>();
      await tester.tap(find.text('重试'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 25));
      expect(find.text('重试').hitTestable(), findsNothing);
      request.complete('[ar:歌手]\n[00:00.50]海岸');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      final fades = tester.widgetList<FadeTransition>(
        find.ancestor(
          of: keyed('lyrics-lines'),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(
        fades.map((fade) => fade.opacity.value),
        contains(inExclusiveRange(0.0, 1.0)),
      );
      await tester.pumpAndSettle();
      expect(find.text('海岸'), findsOneWidget);
      expect(keyed('lyrics-loading'), findsNothing);
    },
  );

  testWidgets(
    'desktop presents a two column layout, failed library can retry',
    (tester) async {
      final studio = TestStudio()..broken = true;
      await launch(tester, studio, size: const Size(1280, 740));
      expect(find.text('曲库读取失败'), findsOneWidget);
      studio.broken = false;
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('地表来信')).dx,
        greaterThan(tester.getTopLeft(find.text('Tidal Forms')).dx),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
