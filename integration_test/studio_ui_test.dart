import 'package:aonia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/studio_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('cloud discovery opens a playable song and interactive lyrics', (
    tester,
  ) async {
    final studio = TestStudio();
    await tester.pumpWidget(AoniaApp(connect: () async => studio));
    await tester.pumpAndSettle();
    Finder keyed(String name) => find.byKey(ValueKey(name));
    await tester.ensureVisible(keyed('track-cloud:101'));
    await tester.tap(keyed('track-cloud:101'));
    await tester.pumpAndSettle();
    await tester.tap(keyed('open-player'));
    await tester.pumpAndSettle();
    final touch = keyed('sheet-queue').evaluate().isNotEmpty;
    if (touch || keyed('lyric-1').evaluate().isEmpty) {
      await tester.tap(keyed(touch ? 'sheet-cover' : 'segment-歌词'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(keyed('lyric-1'));
    await tester.tap(keyed('lyric-1'));
    await tester.pumpAndSettle();
    expect(studio.output.calls, contains('seek:20000'));
    expect(keyed('sheet-volume-track'), findsNothing);
    await tester.tap(keyed('sheet-volume'));
    await tester.pumpAndSettle();
    expect(keyed('sheet-volume-track'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
