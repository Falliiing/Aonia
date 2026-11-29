import 'dart:io';
import 'dart:ui' as ui;

import 'package:aonia/main.dart';
import 'package:aonia/studio/track.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as imaging;

import '../test/support/studio_fixture.dart';
import 'preview_profile.dart';

void main() {
  const destination = String.fromEnvironment('AONIA_PREVIEW_DIR');
  testWidgets(
    'render Aonia previews using bundled recordings',
    (tester) async {
      final folder = Directory(destination).absolute;
      final frame = GlobalKey();
      final backend = TestStudio()
        ..saved = [sessions[1], sessions[2]]
        ..featureCall = previewSocial;
      final previousShadowSetting = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = previousShadowSetting);
      Finder byKey(String id) => find.byKey(ValueKey(id));
      await tester.runAsync(() async {
        await folder.create(recursive: true);
        await installPreviewArt();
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
      addTearDown(() => debugNetworkImageHttpClientProvider = null);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      Future<void> settle() async {
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 140)),
        );
        await tester.pumpAndSettle();
      }

      Future<void> show(Size size) async {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: AoniaApp(connect: () async => backend),
          ),
        );
        await settle();
      }

      Future<void> capture(String name) async {
        await tester.runAsync(() async {
          final render =
              frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 1.5);
          try {
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File.fromUri(folder.uri.resolve('$name.png')).writeAsBytes(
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

      await show(const Size(1180, 720));
      await capture('desktop');
      await tester.tap(byKey('nav-3'));
      await settle();
      await capture('profile');
      await show(const Size(390, 812));
      await capture('profile-mobile');
      await tester.tap(byKey('segment-笔记'));
      await settle();
      await capture('profile-notes');
      await tester.tap(byKey('nav-2'));
      await settle();
      await tester.tap(byKey('segment-朋友圈'));
      await settle();
      await capture('friends');
      await tester.tap(byKey('nav-0'));
      await settle();
      await show(const Size(390, 812));
      await capture('mobile');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.dark;
      addTearDown(
        tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
      );
      await settle();
      await capture('dark');
      tester.binding.platformDispatcher.platformBrightnessTestValue =
          Brightness.light;
      await settle();
      await tester.tap(byKey('features'));
      await settle();
      await capture('services');
      await tester.tap(find.bySemanticsLabel('返回').first);
      await settle();
      await tester.tap(byKey('feature-play'));
      await settle();
      await tester.tap(byKey('open-player'));
      await settle();
      await capture('player');
      await tester.tap(byKey('close-sheet'));
      await settle();
      await show(const Size(390, 480));
      await capture('water');
      final animation = imaging.GifEncoder(repeat: 0);
      final dock = tester.getRect(byKey('dock-offset'));
      final crop = Rect.fromLTRB(0, dock.top - 14, 390, dock.bottom + 8);
      Future<void> sample(int duration) async {
        await tester.runAsync(() async {
          final render =
              frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 1.5);
          try {
            final raw = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final full = imaging.Image.fromBytes(
              width: image.width,
              height: image.height,
              bytes: raw.buffer,
              bytesOffset: raw.offsetInBytes,
              numChannels: 4,
            );
            animation.addFrame(
              imaging.copyCrop(
                full,
                x: 0,
                y: (crop.top * 1.5).round(),
                width: image.width,
                height: (crop.height * 1.5).round(),
              ),
              duration: duration,
            );
          } finally {
            image.dispose();
          }
        });
      }

      await sample(65);
      final gesture = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await gesture.addPointer(location: Offset.zero);
      await gesture.moveTo(tester.getCenter(byKey('nav-2')));
      await tester.pump();
      for (int index = 0; index < 8; index++) {
        await tester.pump(const Duration(milliseconds: 32));
        await sample(3);
      }
      await sample(40);
      await gesture.moveTo(tester.getCenter(byKey('nav-0')));
      await tester.pump();
      for (int index = 0; index < 8; index++) {
        await tester.pump(const Duration(milliseconds: 32));
        await sample(3);
      }
      await gesture.down(tester.getCenter(byKey('nav-0')));
      for (final delta in [
        -8.0,
        -10.0,
        -16.0,
        -24.0,
        -42.0,
        -58.0,
        38.0,
        42.0,
        42.0,
        34.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
        16.0,
      ]) {
        await gesture.moveBy(Offset(delta, 0));
        await tester.pump(const Duration(milliseconds: 32));
        await sample(4);
      }
      await gesture.up();
      for (int index = 0; index < 9; index++) {
        await tester.pump(const Duration(milliseconds: 35));
        await sample(4);
      }
      await settle();
      await sample(80);
      await gesture.removePointer();
      await tester.runAsync(
        () =>
            File.fromUri(folder.uri.resolve('navigation.gif'))
                .writeAsBytes(animation.finish()!),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
    skip: destination.isEmpty,
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
