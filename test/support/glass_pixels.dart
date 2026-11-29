import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aonia/ui/glass_nav.dart';
import 'package:aonia/ui/water_scene.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

class _Stripes extends CustomPainter {
  const _Stripes(this.phase);
  final int phase;
  @override
  void paint(Canvas canvas, Size size) {
    if (phase == 8) {
      canvas.drawColor(const Color(0xff30538e), BlendMode.src);
      final cool = Paint()..color = const Color(0xff96c6fc);
      for (int left = 0; left < size.width; left += 2) {
        canvas.drawRect(
          Rect.fromLTWH(left.toDouble(), 0, 1, size.height),
          cool,
        );
      }
      return;
    }
    canvas.drawColor(const Color(0xfffafafa), BlendMode.src);
    final paint = Paint()..color = const Color(0xffec102e);
    for (int left = phase; left < size.width; left += 8) {
      canvas.drawRect(Rect.fromLTWH(left.toDouble(), 0, 3, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_Stripes old) => old.phase != phase;
}

Future<void> verifyNavOptics(WidgetTester tester) async {
  const size = Size(380, 144);
  final shot = GlobalKey(), phase = ValueNotifier(0), scene = WaterSceneLink();
  addTearDown(phase.dispose);
  int index = 0;
  await tester.pumpWidget(
    CupertinoApp(
      home: CupertinoPageScaffold(
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: shot,
            child: SizedBox.fromSize(
              size: size,
              child: StatefulBuilder(
                builder: (context, set) => Stack(
                  children: [
                    Positioned.fill(
                      child: WaterScene(
                        link: scene,
                        child: ValueListenableBuilder(
                          valueListenable: phase,
                          builder: (_, value, child) =>
                              CustomPaint(painter: _Stripes(value)),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 24,
                      top: 36,
                      width: 332,
                      child: GlassNav(
                        index: index,
                        onSelect: (next) => set(() => index = next),
                        scene: scene,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Future<void> frames() async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 80)),
    );
    for (int frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 55));
    }
  }

  Future<Uint8List> pixels() async {
    final render =
        shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() async {
      final image = await render.toImage();
      try {
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        image.dispose();
      }
    }))!;
  }

  int redness(Uint8List image, int left, int top) {
    final offset = (top * 380 + left) * 4;
    return image[offset] - image[offset + 1];
  }

  await frames();
  final throughRail = await pixels();
  await tester.tap(find.byKey(const ValueKey('nav-1')));
  await frames();
  final lens = await pixels();
  phase.value = 4;
  await frames();
  final shifted = await pixels();
  int displaced = 0, follows = 0;
  final bounds = tester
      .getRect(find.byKey(const ValueKey('glass-lens')))
      .shift(-tester.getTopLeft(find.byKey(shot)))
      .deflate(2);
  final aperture = RRect.fromRectAndRadius(
    bounds,
    Radius.circular(bounds.height / 2),
  );
  for (int top = bounds.top.ceil(); top < bounds.bottom; top++) {
    for (int left = bounds.left.ceil(); left < bounds.right; left++) {
      if (!aperture.contains(Offset(left + .5, top + .5)) ||
          (left - bounds.center.dx).abs() < 14) {
        continue;
      }
      final value = redness(lens, left, top);
      if (left % 8 >= 3 && value > redness(throughRail, left, top) + 29) {
        displaced++;
      }
      if ((value - redness(shifted, left, top)).abs() > 35) follows++;
    }
  }
  expect(
    displaced,
    greaterThan(20),
    reason:
        'Red stripes must bend into originally clear pixels under the capsule.',
  );
  expect(
    follows,
    greaterThan(70),
    reason: 'The lens must resample a changed background.',
  );
  final variation = [
    for (int left = 195; left < 211; left++) redness(lens, left, 80),
  ];
  variation.sort();
  expect(
    variation.last - variation.first,
    greaterThan(115),
    reason: 'The clear rail must preserve the contrast of detail behind it.',
  );
  final railRect = tester
      .getRect(find.byKey(const ValueKey('glass-rail')))
      .shift(-tester.getTopLeft(find.byKey(shot)));
  final railShape = RRect.fromRectAndRadius(
    railRect.deflate(2),
    Radius.circular(railRect.height / 2),
  );
  final rightCap = railRect.right - railRect.height / 2;
  int bent = 0;
  for (int left = rightCap.ceil(); left < railRect.right; left++) {
    for (int top = railRect.top.ceil(); top < railRect.bottom; top++) {
      if (!railShape.contains(Offset(left + .5, top + .5)) || left % 8 < 3) {
        continue;
      }
      if (redness(lens, left, top) - redness(lens, left, 8) > 30 &&
          (redness(lens, left, top) - redness(shifted, left, top)).abs() > 24) {
        bent++;
      }
    }
  }
  expect(
    bent,
    greaterThan(12),
    reason: 'The rail rim must displace a live pattern, not just tint it.',
  );
  phase.value = 8;
  await frames();
  final cool = await pixels();
  for (final start in [bounds.center.dx.round() + 18, 246]) {
    final row = bounds.center.dy.round();
    int totalChange = 0;
    for (int left = start; left < start + 10; left++) {
      final sample = redness(cool, left, row);
      totalChange += redness(lens, left, row) - sample;
    }
    expect(
      totalChange / 10,
      greaterThan(40),
      reason: 'Both materials must transmit a large change in background hue.',
    );
  }
  await tester.pumpWidget(const SizedBox.shrink());
}
