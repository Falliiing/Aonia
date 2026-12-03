import 'dart:io';
import 'dart:ui' as ui;

import 'package:aonia/main.dart';
import 'package:aonia/ui/appearance.dart';
import 'package:aonia/ui/glass_nav.dart';
import 'package:aonia/ui/water_scene.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp;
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
    'render Aonia previews using a simulated cloud account',
    (tester) async {
      final folder = Directory(destination).absolute;
      final frame = GlobalKey();
      final backend = TestStudio()..featureCall = previewSocial;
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
      await tester.tap(byKey('sidebar-account'));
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
      await tester.ensureVisible(byKey('track-cloud:101'));
      await tester.tap(byKey('track-cloud:101'));
      await settle();
      await tester.tap(byKey('open-player'));
      await settle();
      await capture('player');
      await tester.tap(byKey('close-sheet'));
      await settle();
      await show(const Size(390, 480));
      await capture('water');
      const stageSize = Size(448, 144);
      tester.view.physicalSize = stageSize;
      final scene = WaterSceneLink();
      final look = Appearance()..tint = StudioTint.ocean;
      addTearDown(scene.dispose);
      addTearDown(look.dispose);
      final cover = (await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(
          await File('assets/art/tidal.jpg').readAsBytes(),
          targetWidth: 800,
        );
        try {
          return (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
      }))!;
      addTearDown(cover.dispose);
      var selected = 0;
      await tester.pumpWidget(
        CupertinoApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: frame,
            child: AppearanceScope(
              appearance: look,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WaterScene(
                    link: scene,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RawImage(image: cover, fit: BoxFit.cover),
                        const ColoredBox(color: Color(0xb0e5f3f5)),
                      ],
                    ),
                  ),
                  Center(
                    child: SizedBox(
                      width: 372,
                      height: 88,
                      child: StatefulBuilder(
                        builder: (context, setState) => GlassNav(
                          index: selected,
                          scene: scene,
                          onSelect: (value) => setState(() => selected = value),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await settle();
      final animation = imaging.GifEncoder(repeat: 0);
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
            animation.addFrame(full, duration: duration);
          } finally {
            image.dispose();
          }
        });
      }

      await sample(50);
      final gesture = await tester.createGesture(
        kind: ui.PointerDeviceKind.mouse,
      );
      await gesture.addPointer(location: Offset.zero);
      final first = tester.getCenter(byKey('nav-0'));
      final third = tester.getCenter(byKey('nav-2'));
      final origin = tester.getCenter(byKey('glass-rail'));
      Future<void> advance(int frames) async {
        for (var tick = 0; tick < frames; tick++) {
          await tester.pump(const Duration(milliseconds: 40));
          await sample(4);
        }
      }

      await gesture.moveTo(first);
      await gesture.down(first);
      for (var tick = 1; tick <= 8; tick++) {
        await gesture.moveTo(first.translate(-10.0 * tick, 0));
        await advance(1);
      }
      await advance(5);
      expect(
        tester.getCenter(byKey('glass-rail')).dx,
        lessThan(origin.dx - 1),
      );
      final edge = first.translate(-80, 0);
      for (var tick = 1; tick <= 22; tick++) {
        await gesture.moveTo(Offset.lerp(edge, third, tick / 22)!);
        await advance(1);
      }
      await advance(6);
      await gesture.up();
      await advance(8);
      expect(selected, 2);
      await sample(45);
      await tester.tap(byKey('nav-0'));
      await gesture.removePointer();
      await advance(10);
      expect(selected, 0);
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
