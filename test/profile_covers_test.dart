import 'dart:io';
import 'dart:typed_data';

import 'package:aonia/features/social.dart';
import 'package:aonia/studio/profile_covers.dart';
import 'package:aonia/ui/profile_card.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as bitmap;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final photo = bitmap.encodePng(
    bitmap.Image(width: 8, height: 5)..clear(bitmap.ColorRgb8(34, 52, 72)),
  );

  test('selected background survives reopening, stays account-scoped and can be reset', () async {
    final directory = await Directory.systemTemp.createTemp(
      'aonia-cover-test-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final store = ProfileCovers(directory);
    await store.set('17', photo);
    final reopened = ProfileCovers(directory);
    final bytes = await reopened.read('17');
    expect(bitmap.decodePng(bytes!)!.width, 8);
    expect(await reopened.read('18'), isNull);
    await expectLater(
      reopened.set('17', Uint8List.fromList([0, 1, 2])),
      throwsA(anything),
    );
    expect(await reopened.read('17'), orderedEquals(bytes));
    await reopened.set('17', null);
    expect(await store.read('17'), isNull);
  });

  testWidgets(
    'a device cover wins over a cloud URL; edit affordance is explicit',
    (tester) async {
      final local = Future.value(photo);
      Widget show({required bool own}) => CupertinoApp(
        home: Center(
          child: ProfileCard(
            user: const SocialUser(
              '17',
              '听众',
              cover: 'https://p1.music.126.net/old.jpg',
            ),
            deviceCover: own ? local : null,
            onEditCover: own ? (context) {} : null,
            onArchive: null,
          ),
        ),
      );
      await tester.pumpWidget(show(own: true));
      await tester.pumpAndSettle();
      expect(find.byKey(ObjectKey(photo)), findsOneWidget);
      expect(find.byKey(const ValueKey('edit-profile-cover')), findsOneWidget);
      await tester.pumpWidget(show(own: false));
      await tester.pumpAndSettle();
      expect(find.byKey(ObjectKey(photo)), findsNothing);
      expect(find.byKey(const ValueKey('edit-profile-cover')), findsNothing);
    },
  );

  testWidgets('a narrow profile keeps its stats, archive and editor tappable', (
    tester,
  ) async {
    final events = <Object>[];
    await tester.pumpWidget(
      CupertinoApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
          child: Center(
            child: SizedBox(
              width: 288,
              child: ProfileCard(
                user: const SocialUser(
                  '17',
                  '一直在给歌单挑名字的长昵称听众',
                  signature: '把路过的歌留在这里，也把收藏的唱片留在这里。',
                  follows: 0,
                  followers: 321072,
                ),
                total: Future.value('1260 小时'),
                onArchive: () => events.add('archive'),
                onConnections: events.add,
                onEditCover: (_) => events.add('edit'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Finder keyed(String key) => find.byKey(ValueKey(key));
    final following = keyed('connections-关注');
    final archive = keyed('listening-archive');
    expect(
      tester.getBottomLeft(following).dy,
      lessThan(tester.getTopLeft(archive).dy),
    );
    expect(find.text('0'), findsOneWidget);
    expect(find.text('累计 1260 小时'), findsOneWidget);
    for (final entry in [
      following,
      keyed('connections-粉丝'),
      archive,
      keyed('edit-profile-cover'),
    ]) {
      expect(tester.getSize(entry).height, greaterThanOrEqualTo(44));
      await tester.tap(entry);
      await tester.pumpAndSettle();
    }
    expect(events, [false, true, 'archive', 'edit']);
    expect(tester.takeException(), isNull);
  });
}
