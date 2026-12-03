import 'dart:ui' as ui;

import 'package:aonia/ui/water_scene.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Android glass only takes snapshots while resumed', (
    tester,
  ) async {
    final link = WaterSceneLink.withAsyncSnapshots();
    final target = GlobalKey(), pixels = ValueNotifier<ui.Image?>(null);
    var started = 0;
    var current = true, listen = false;
    void capture() => link.captureSoon(
      target: target,
      padding: 0,
      ratio: (_) {
        started++;
        return 1;
      },
      isCurrent: () => current,
      pixels: pixels,
    );

    void changed() {
      if (listen) capture();
    }

    Future<void> lifecycle(AppLifecycleState state) =>
        tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.lifecycle.name,
          const StringCodec().encodeMessage(state.toString()),
          (_) {},
        );

    await lifecycle(AppLifecycleState.resumed);
    await tester.pumpWidget(
      Center(
        child: SizedBox.square(
          dimension: 40,
          child: Stack(
            alignment: Alignment.topLeft,
            fit: StackFit.expand,
            children: [
              WaterScene(
                link: link,
                child: const ColoredBox(color: Color(0xff136589)),
              ),
              SizedBox.expand(key: target),
            ],
          ),
        ),
      ),
    );
    addTearDown(() {
      pixels.value?.dispose();
      pixels.dispose();
      link.dispose();
    });
    link.addListener(changed);

    capture();
    await lifecycle(AppLifecycleState.inactive);
    await tester.pump();
    expect(started, 0, reason: 'suppress an already queued capture on lock');

    await lifecycle(AppLifecycleState.paused);
    capture();
    await tester.pump();
    expect(started, 0);

    listen = true;
    await lifecycle(AppLifecycleState.resumed);
    await tester.pump();
    listen = false;
    expect(started, 1, reason: 'recapture when the surface becomes visible');
    for (var attempt = 0; pixels.value == null && attempt < 30; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    final image = pixels.value;
    expect(image?.width, 40);
    expect(image?.height, 40);

    capture();
    current = false;
    await tester.pump();
    expect(started, 1, reason: 'do not sample for an obsolete target');
    expect(pixels.value, same(image));
    link.removeListener(changed);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
