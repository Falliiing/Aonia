import 'dart:io';
import 'dart:ui' as ui;

import 'package:aonia/api/netease.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/library/native_audio.dart';
import 'package:aonia/main.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/ui/record_widgets.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';

class _Network extends HttpOverrides {
  HttpClient open() =>
      super.createHttpClient(null)
        ..connectionTimeout = const Duration(seconds: 10);
}

class _SilentOutput implements AudioOutput, NetworkAudioOutput {
  @override
  Stream<PlaybackPhase> get phase => const Stream.empty();
  @override
  Stream<Duration> get position => const Stream.empty();
  @override
  Stream<Duration> get duration => const Stream.empty();
  @override
  Future<void> playUrl(Uri address) async => expect(address.scheme, 'https');
  @override
  Future<void> close() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('read-only render');
}

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'render public charts and the authorized player, without an account',
    (tester) async {
      final directory = Directory(
        Platform.environment['AONIA_PUBLIC_PREVIEWS']!,
      ).absolute;
      await directory.create(recursive: true);
      final network = _Network();
      debugNetworkImageHttpClientProvider = network.open;
      final backend = NativeStudio(
        directory,
        _SilentOutput(),
        online: () =>
            NeteaseMusic(offline: false, httpClient: IOClient(network.open())),
      );
      final frame = GlobalKey();
      final oldShadow = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() {
        debugDisableShadows = oldShadow;
        debugNetworkImageHttpClientProvider = null;
      });
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1200, 760);
      await tester.binding.setSurfaceSize(const Size(1200, 760));
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      await tester.runAsync(() async {
        await (FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(
              rootBundle.load(
                'packages/cupertino_icons/assets/CupertinoIcons.ttf',
              ),
            ))
            .load();
        if (Platform.isWindows) {
          final fonts = '${Platform.environment['SystemRoot']}\\Fonts';
          final loader = FontLoader('Microsoft YaHei');
          for (final name in ['msyh.ttc', 'msyhbd.ttc']) {
            loader.addFont(
              File('$fonts/$name').readAsBytes().then(ByteData.sublistView),
            );
          }
          await loader.load();
        }
      });
      Finder keyed(String id) => find.byKey(ValueKey(id));
      Future<void> advance() async {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump(const Duration(milliseconds: 120));
      }

      Future<void> until(Finder what) async {
        for (var n = 0; n < 120 && what.hitTestable().evaluate().isEmpty; n++) {
          await advance();
        }
        expect(what.hitTestable(), findsWidgets);
      }

      Future<void> shot(String name) async {
        for (var n = 0; n < 5; n++) {
          await advance();
        }
        await tester.runAsync(() async {
          final boundary =
              frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File.fromUri(directory.uri.resolve('$name.png')).writeAsBytes(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            );
          } finally {
            image.dispose();
          }
        });
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: frame,
          child: AoniaApp(connect: () async => backend),
        ),
      );
      await until(keyed('nav-2'));
      final discoveries = find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key as ValueKey<String>).value.startsWith(
              'recommended-list-',
            ),
      );
      await until(find.byType(TrackRow));
      await shot('discover');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      await shot('discover-dark');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      await tester.pump();
      for (
        var step = 0;
        step < 12 && discoveries.hitTestable().evaluate().isEmpty;
        step++
      ) {
        await tester.dragFrom(const Offset(820, 600), const Offset(0, -270));
        await advance();
      }
      await until(discoveries);
      await Scrollable.ensureVisible(
        tester.element(keyed('open-discovery')),
        alignment: .05,
      );
      await shot('discover-playlists');
      Scrollable.of(tester.element(discoveries.hitTestable().first)).position
          .jumpTo(0);
      tester.view.physicalSize = const Size(390, 844);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await shot('discover-mobile');
      if (const bool.fromEnvironment('AONIA_DISCOVERY_ONLY')) {
        await tester.pumpWidget(const SizedBox.shrink());
        return;
      }
      tester.view.physicalSize = const Size(1200, 760);
      await tester.binding.setSurfaceSize(const Size(1200, 760));
      final chartTab = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.key == const ValueKey('nav-2') &&
            widget.properties.label == '排行榜',
      );
      await until(chartTab);
      for (var tick = 0; tick < 5; tick++) {
        await advance();
      }
      await tester.tap(chartTab);
      final charts = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('online-playlist-'),
      );
      await until(charts);
      await tester.tap(charts.hitTestable().first);
      final tracks = find.byType(TrackRow);
      await until(tracks);
      for (final track in tester.widgetList<TrackRow>(tracks).take(6)) {
        final button = keyed('track-${track.track.id}');
        if (button.hitTestable().evaluate().isEmpty) continue;
        await tester.tap(button);
        for (var n = 0; n < 40 && keyed('mini-glass').evaluate().isEmpty; n++) {
          await advance();
        }
        if (keyed('mini-glass').evaluate().isNotEmpty) break;
      }
      await until(keyed('open-player'));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      for (final dark in [false, true]) {
        tester.binding.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        await shot('public-bar-${dark ? "dark" : "light"}');
        await tester.tap(keyed('open-player'));
        await mouse.moveTo(tester.view.physicalSize.center(Offset.zero));
        await until(keyed('segment-歌词'));
        await tester.tap(keyed('segment-歌词'));
        await until(keyed('lyrics-lines'));
        await shot('public-sheet-${dark ? "dark" : "light"}');
        await mouse.moveTo(Offset.zero);
        for (var tick = 0; tick < 20; tick++) {
          await advance();
        }
        await shot('public-quiet-${dark ? "dark" : "light"}');
        await mouse.moveTo(tester.view.physicalSize.center(Offset.zero));
        await until(keyed('close-sheet'));
        await tester.tap(keyed('close-sheet'));
        for (var n = 0; n < 5; n++) {
          await advance();
        }
      }
      await mouse.removePointer();
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      await tester.pump();
      await tester.tap(keyed('app-settings'));
      await until(keyed('segment-浅色'));
      await shot('settings');
      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
