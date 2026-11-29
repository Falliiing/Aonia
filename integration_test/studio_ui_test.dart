import 'dart:io';
import 'dart:ui' as ui;

import 'package:aonia/library/local_music_library.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/library/native_audio.dart';
import 'package:aonia/main.dart';
import 'package:aonia/studio/backend.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'native library, branded sleeves, playback, player sheet and local import',
    (tester) async {
      final root = await Directory.systemTemp.createTemp('aonia-ui-');
      addTearDown(() => root.delete(recursive: true));
      final backend = NativeStudio(
        LocalPlayer(
          LocalMusicLibrary(root),
          NativeAudioOutput(),
          () async => [
            AudioImport('测试导入.wav', () async* {
              final bytes = await rootBundle.load('assets/audio/dunes.wav');
              yield bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              );
            }),
          ],
        ),
      );
      final boundary = GlobalKey();
      final app = AoniaApp(connect: () async => backend);
      Finder keyed(String value) => find.byKey(ValueKey(value));
      Future<void> show(Size size) async {
        await tester.pumpWidget(
          Align(
            alignment: Alignment.topLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox.fromSize(
                size: size,
                child: RepaintBoundary(
                  key: boundary,
                  child: MediaQuery(
                    data: MediaQueryData(size: size),
                    child: app,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> capture(String name) async {
        const path = String.fromEnvironment('AONIA_PREVIEW_DIR');
        if (path.isEmpty) return;
        final target = Directory(path);
        await target.create(recursive: true);
        final repaint =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await repaint.toImage(pixelRatio: 1.5);
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File.fromUri(target.uri.resolve('$name.png')).writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      }

      await show(const Size(1180, 720));
      expect(find.text('Tidal Forms'), findsOneWidget);
      await capture('desktop');
      await show(const Size(390, 420));
      await capture('water');
      await show(const Size(390, 812));
      await capture('mobile');
      await tester.tap(keyed('features'));
      await tester.pumpAndSettle();
      await capture('services');
      await tester.enterText(keyed('feature-search'), '/inner/version');
      await tester.pumpAndSettle();
      await tester.tap(keyed('feature-inner_version'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('feature-run'));
      await tester.pumpAndSettle();
      expect(find.textContaining('4.41.1'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(keyed('feature-play'));
      for (
        var attempt = 0;
        attempt < 20 && keyed('open-player').evaluate().isEmpty;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(keyed('open-player'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 240));
      await tester.tap(keyed('open-player'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('正在播放'), findsOneWidget);
      final paused = backend.output.phase
          .firstWhere((phase) => phase == PlaybackPhase.paused)
          .timeout(const Duration(seconds: 10));
      await tester.tap(keyed('sheet-play'));
      await paused;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await capture('player');
      await tester.tap(keyed('close-sheet'));
      await tester.pumpAndSettle();
      await tester.tap(keyed('import'));
      await tester.pumpAndSettle();
      for (
        var attempt = 0;
        attempt < 30 && find.text('测试导入').evaluate().isEmpty;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('测试导入'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );
}
