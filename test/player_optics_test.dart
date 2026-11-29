import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aonia/ui/liquid_surface.dart';
import 'package:aonia/ui/water_scene.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScenePattern extends CustomPainter {
  const _ScenePattern(this.phase);
  final int phase;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xffeef2f5), BlendMode.src);
    if (phase < 0) return;
    final blue = Paint()..color = const Color(0xff224281);
    for (int left = phase; left < size.width; left += 14) {
      canvas.drawRect(Rect.fromLTWH(left.toDouble(), 0, 6, size.height), blue);
    }
  }

  @override
  bool shouldRepaint(_ScenePattern old) => old.phase != phase;
}

void main() {
  for (final panel in [false, true]) {
    testWidgets(
      'the ${panel ? "sheet" : "mini player"} bends live edges, diffuses the center and has no rectangular shadow',
      (tester) async {
        final frame = GlobalKey(), link = WaterSceneLink();
        final phase = ValueNotifier(0), enabled = ValueNotifier(false);
        final original = debugDisableShadows;
        debugDisableShadows = false;
        addTearDown(() {
          debugDisableShadows = original;
          phase.dispose();
          enabled.dispose();
          link.dispose();
        });
        final height = panel ? 162.0 : 68.0;
        const width = 350;
        await tester.pumpWidget(
          CupertinoApp(
            home: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: frame,
                child: SizedBox(
                  width: width.toDouble(),
                  height: height + 68,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: WaterScene(
                          link: link,
                          child: ValueListenableBuilder(
                            valueListenable: phase,
                            builder: (_, value, _) =>
                                CustomPaint(painter: _ScenePattern(value)),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 28,
                        right: 28,
                        top: 26,
                        height: height,
                        child: ValueListenableBuilder(
                          valueListenable: enabled,
                          builder: (_, active, _) => LiquidSurface(
                            scene: active ? link : null,
                            radius: panel ? 40 : 34,
                            panel: panel,
                            diffusion: panel ? 32 : 11,
                            density: panel ? .62 : .28,
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        Future<Uint8List> read() async {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 45)),
          );
          for (var iteration = 0; iteration < 5; iteration++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
          return (await tester.runAsync(() async {
            final boundary =
                frame.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final shot = await boundary.toImage();
            try {
              final data = (await shot.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              ))!;
              return data.buffer.asUint8List(
                data.offsetInBytes,
                data.lengthInBytes,
              );
            } finally {
              shot.dispose();
            }
          }))!;
        }

        int red(Uint8List data, int column, int row) =>
            data[(row * width + column) * 4];
        final diffused = await read();
        enabled.value = true;
        final refracted = await read();
        phase.value = 7;
        final shifted = await read();
        var changedRim = 0, changingWithScene = 0;
        for (int row = 28; row < 34; row++) {
          for (int column = 85; column < 265; column++) {
            if ((red(refracted, column, row) - red(diffused, column, row))
                    .abs() >
                20) {
              changedRim++;
            }
            if ((red(refracted, column, row) - red(shifted, column, row))
                    .abs() >
                28) {
              changingWithScene++;
            }
          }
        }
        expect(changedRim, greaterThan(65));
        expect(changingWithScene, greaterThan(65));
        final middle = 26 + height ~/ 2;
        final center = [
          for (int column = 120; column < 163; column++)
            red(refracted, column, middle),
        ]..sort();
        expect(
          center.last - center.first,
          lessThan(18),
          reason: 'fine text behind the glass should be diffused',
        );
        phase.value = -1;
        final shadow = await read();
        final outside = red(shadow, 2, 2);
        expect(
          (red(shadow, 29, 27) - outside).abs(),
          lessThan(5),
          reason: 'corners outside the silhouette stay clear',
        );
        expect(
          red(shadow, width ~/ 2, 26 + height.toInt() + 2),
          lessThan(outside - 2),
          reason: 'the contact shadow must extend below the widget bounds',
        );
        expect(
          (red(shadow, 27, middle) - red(shadow, 26, middle)).abs(),
          lessThan(8),
          reason: 'no hard rectangular cutoff',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
