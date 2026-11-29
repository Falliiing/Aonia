import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aonia/ui/glass_nav.dart';
import 'package:aonia/ui/water_scene.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

class _Target extends CustomPainter {
  const _Target(this.phase);
  final int phase;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xfffffcf3), BlendMode.src);
    final paint = Paint()..color = const Color(0xffff1040);
    for (int left = phase; left < size.width; left += 7) {
      canvas.drawRect(Rect.fromLTWH(left.toDouble(), 10, 2, 100), paint);
    }
    final label = TextPainter(
      text: const TextSpan(
        text: '水 面   REFRACTION   折 射',
        style: TextStyle(color: Color(0xff103f71), fontSize: 23),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, const Offset(28, 69));
    label.dispose();
  }

  @override
  bool shouldRepaint(_Target old) => phase != old.phase;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'water displaces background stripes, follows a drag and resamples the moving source',
    (tester) async {
      const origin = Offset(24, 36), size = Size(380, 144);
      final shot = GlobalKey(),
          scene = WaterSceneLink(),
          phase = ValueNotifier(0);
      addTearDown(phase.dispose);
      int index = 0;
      late ValueChanged<int> select;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: shot,
                child: SizedBox.fromSize(
                  size: size,
                  child: StatefulBuilder(
                    builder: (context, set) {
                      select = (value) => set(() => index = value);
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: WaterScene(
                              link: scene,
                              child: ValueListenableBuilder<int>(
                                valueListenable: phase,
                                builder: (_, value, child) =>
                                    CustomPaint(painter: _Target(value)),
                              ),
                            ),
                          ),
                          Positioned(
                            left: origin.dx,
                            top: origin.dy,
                            width: 332,
                            child: GlassNav(
                              index: index,
                              onSelect: select,
                              scene: scene,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      Future<void> frames() async {
        for (var frame = 0; frame < 8; frame++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
      }

      Future<Uint8List> pixels() async {
        final renderer =
            shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await renderer.toImage();
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return data.buffer.asUint8List(
            data.offsetInBytes,
            data.lengthInBytes,
          );
        } finally {
          image.dispose();
        }
      }

      bool stripe(Uint8List bytes, int left, int top) {
        final pos = (top * size.width.toInt() + left) * 4;
        return bytes[pos] - bytes[pos + 1] > 70;
      }

      await frames();
      final bare = await pixels();
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('nav-0'))),
      );
      await gesture.moveBy(const Offset(80, 0));
      await tester.pump();
      expect(
        index,
        0,
        reason: 'Dragging previews the lens without changing pages.',
      );
      await gesture.up();
      await frames();
      expect(index, 1);
      final bent = await pixels();
      int movedBackground = 0, clear = 0, referenceLines = 0;
      for (var top = 54; top <= 62; top++) {
        for (var left = 133; left <= 167; left++) {
          if ((left - 150).abs() < 12) continue;
          if (stripe(bent, left, top) &&
              !stripe(bare, left, top) &&
              left % 7 > 1) {
            movedBackground++;
          }
        }
        for (var left = 172; left < 209; left++) {
          if (left % 7 <= 1) referenceLines++;
          if (left % 7 <= 1 && stripe(bent, left, top)) clear++;
        }
      }
      expect(
        movedBackground,
        greaterThan(7),
        reason: 'Red lines must move into formerly clear pixels under the lens, away from the icon.',
      );
      expect(
        clear / referenceLines,
        greaterThan(.85),
        reason: 'Between lenses the same lines must remain aligned, untinted enough to resolve.',
      );
      phase.value = 3;
      await frames();
      final changed = await pixels();
      int followed = 0;
      for (var left = 172; left < 209; left++) {
        if (left % 7 == 3 &&
            stripe(changed, left, 60) &&
            !stripe(bent, left, 60)) {
          followed++;
        }
      }
      expect(followed, greaterThanOrEqualTo(4));
      await tester.tap(find.byKey(const ValueKey('nav-3')));
      await tester.pump(const Duration(milliseconds: 24));
      select(0);
      await frames();
      final retargeted = await pixels();
      int bentAtFirst = 0;
      for (var top = 54; top <= 62; top++) {
        for (var left = 53; left <= 87; left++) {
          if ((left - 70).abs() < 12) continue;
          if (stripe(retargeted, left, top) && !stripe(changed, left, top)) {
            bentAtFirst++;
          }
        }
      }
      expect(
        bentAtFirst,
        greaterThan(7),
        reason: 'An external page change must retarget a moving droplet.',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
