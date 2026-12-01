import 'dart:io';
import 'dart:ui' as ui;

import 'package:aonia/api/netease.dart';
import 'package:aonia/studio/album_art_cache.dart';
import 'package:aonia/studio/lyrics.dart';
import 'package:aonia/studio/track.dart';
import 'package:aonia/ui/floating_player.dart';
import 'package:aonia/ui/floating_wire.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';
import 'package:image/image.dart' as image;

class _Network extends HttpOverrides {
  HttpClient client() =>
      super.createHttpClient(null)
        ..connectionTimeout = const Duration(seconds: 10);
}

void main() {
  testWidgets(
    'render the production floating stage and record its real hover transition',
    (tester) async {
      final root = Directory(Platform.environment['AONIA_PUBLIC_PREVIEWS']!)
          .absolute;
      final boundary = GlobalKey();
      final dark = ValueNotifier(false);
      addTearDown(dark.dispose);
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final oldShadows = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = oldShadows);
      final data = (await tester.runAsync(() async {
        await root.create(recursive: true);
        final network = _Network();
        final service = NeteaseMusic(
          offline: false,
          httpClient: IOClient(network.client()),
        );
        final art = AlbumArtCache(root, client: IOClient(network.client()));
        try {
          await (FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(
                rootBundle.load(
                  'packages/cupertino_icons/assets/CupertinoIcons.ttf',
                ),
              ))
              .load();
          if (Platform.isWindows) {
            final fonts = '${Platform.environment['SystemRoot']}/Fonts';
            final loader = FontLoader('Microsoft YaHei');
            for (final name in ['msyh.ttc', 'msyhbd.ttc']) {
              loader.addFont(
                File('$fonts/$name').readAsBytes().then(ByteData.sublistView),
              );
            }
            await loader.load();
          }
          const id = '186016';
          final detail = await service.call(NeteaseEndpoint.songDetail, {
            'ids': id,
          });
          final track = StudioTrack.fromCloud(
            (detail['body']['songs'] as List).first,
          )!;
          final lines = parseLyrics(
            (await service.lyrics(id))['body']['lrc']['lyric'],
          );
          final cached = await art.resolve(track.id, track.art, download: true);
          if (cached == null || lines.isEmpty) {
            throw StateError('Public artwork or lyrics unavailable');
          }
          return FloatingState(
            track: track.id,
            title: track.title,
            artist: track.credit,
            path: cached.toFilePath(),
            lines: lines,
            active: activeLyric(lines, const Duration(seconds: 93)),
            playing: true,
            previous: true,
            next: true,
            loaded: true,
          );
        } finally {
          service.close();
          art.close();
        }
      }))!;
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      final localFrames = <List<int>>[];
      final scrollFrames = <List<int>>[];
      final playback = ValueNotifier(data);
      addTearDown(playback.dispose);
      for (final item in [
        ('caption', const Size(326, 216)),
        ('sleeve', const Size(416, 324)),
        ('ribbon', const Size(560, 212)),
        ('spread', const Size(760, 432)),
      ]) {
        await tester.pumpWidget(
          CupertinoApp(
            home: Center(
              child: RepaintBoundary(
                key: boundary,
                child: SizedBox.fromSize(
                  size: item.$2,
                  child: ValueListenableBuilder(
                    valueListenable: dark,
                    builder: (_, night, _) => CupertinoTheme(
                      data: CupertinoThemeData(
                        brightness: night ? Brightness.dark : Brightness.light,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(36),
                        child: ValueListenableBuilder(
                          valueListenable: playback,
                          builder: (_, song, _) => FloatingStage(
                            data: song,
                            control: (_, [index]) {},
                            dock: () {},
                            close: () {},
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        for (var attempt = 0; attempt < 8; attempt++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump(const Duration(milliseconds: 60));
        }
        Future<void> capture({String? name, List<List<int>>? frames}) async {
          final bytes = (await tester.runAsync(() async {
            final renderer =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final shot = await renderer.toImage();
            try {
              final raw = (await shot.toByteData(
                format: ui.ImageByteFormat.png,
              ))!;
              final png = raw.buffer.asUint8List(
                raw.offsetInBytes,
                raw.lengthInBytes,
              );
              if (name != null) {
                await File.fromUri(root.uri.resolve('$name.png'))
                    .writeAsBytes(png);
              }
              return png;
            } finally {
              shot.dispose();
            }
          }))!;
          if (name == null) (frames ?? localFrames).add(bytes);
        }

        await capture(name: 'floating-${item.$1}');
        if (item.$1 == 'sleeve') {
          await capture();
          final button = tester.getRect(
            find.byKey(const ValueKey('float-transport-glass')),
          );
          await mouse.moveTo(button.center - const Offset(0, 14));
          await tester.pump();
          for (var tick = 0; tick < 13; tick++) {
            await tester.pump(const Duration(milliseconds: 32));
            await capture();
          }
          await mouse.moveTo(Offset.zero);
          await tester.pump(const Duration(seconds: 2));
          for (var tick = 0; tick < 13; tick++) {
            await tester.pump(const Duration(milliseconds: 32));
            await capture();
          }
          await tester.pumpAndSettle();
        }
        if (item.$1 == 'spread') {
          dark.value = true;
          await mouse.moveTo(tester.getCenter(find.byType(FloatingStage)));
          await tester.pumpAndSettle();
          await capture(name: 'floating-spread-dark');
          await mouse.moveTo(Offset.zero);
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();
          await capture(frames: scrollFrames);
          final start = data.active.clamp(0, data.lines.length - 4).toInt();
          for (var index = start + 1; index <= start + 3; index++) {
            playback.value = data.merge({
              'type': 'cursor',
              'track': data.track,
              'active': index,
            });
            await tester.pump();
            for (var step = 0; step < 6; step++) {
              await tester.pump(const Duration(milliseconds: 65));
              await capture(frames: scrollFrames);
            }
          }
        }
      }
      await tester.runAsync(() async {
        final encoder = image.GifEncoder(repeat: 0);
        for (final (index, bytes) in localFrames.indexed) {
          encoder.addFrame(
            image.decodePng(Uint8List.fromList(bytes))!,
            duration:
                index == 0 || index == 13 || index == localFrames.length - 1
                ? 65
                : 3,
          );
        }
        await File.fromUri(root.uri.resolve('floating-hover.gif'))
            .writeAsBytes(encoder.finish()!);
        final scroll = image.GifEncoder(repeat: 0);
        for (final (index, frame) in scrollFrames.indexed) {
          final decoded = image.decodePng(Uint8List.fromList(frame))!;
          scroll.addFrame(
            image.copyResize(decoded, width: 630),
            duration: index % 6 == 0 ? 85 : 6,
          );
        }
        await File.fromUri(root.uri.resolve('lyrics-in-motion.gif'))
            .writeAsBytes(scroll.finish()!);
      });
      await mouse.removePointer();
      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
