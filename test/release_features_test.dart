import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/service.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/studio/media_cache.dart';
import 'package:aonia/studio/search_history.dart';
import 'package:aonia/ui/sheets.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'social_test.dart' show ok;
import 'support/studio_fixture.dart';

Future<Directory> scratch() async {
  final directory = await Directory.systemTemp.createTemp('aonia-release-test');
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}

void main() {
  test(
    'search history moves duplicates first and persists bulk deletion',
    () async {
      final directory = await scratch();
      final history = SearchHistory(directory);
      await Future.wait([
        history.add(' 浮光 '),
        history.add('岛屿'),
        history.add('浮光'),
      ]);
      expect(await SearchHistory(directory).read(), ['浮光', '岛屿']);
      await history.add('夜色');
      await history.remove({'浮光', '夜色'});
      expect(await SearchHistory(directory).read(), ['岛屿']);
      for (var index = 0; index < 20; index++) {
        await history.add('查询 $index');
      }
      final items = await history.read();
      expect(items, hasLength(SearchHistory.capacity));
      expect(items.first, '查询 19');
    },
  );

  testWidgets(
    'narrow search wraps history, deletes selections and reuses a query',
    (tester) async {
      tester.view.physicalSize = const Size(390, 812);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final backend = TestStudio()..featureCall = (_, _) async => ok({});
      final studio = StudioController(backend);
      addTearDown(studio.dispose);
      for (final term in ['第一张唱片', '没有名字的岛屿', '海岸线上的合唱团', '夜色里的灯']) {
        await studio.searchHistory.add(term);
      }
      await tester.pumpWidget(CupertinoApp(home: SearchPage(studio: studio)));
      await tester.pumpAndSettle();
      Finder chip(String term) =>
          find.byKey(ValueKey(('history-search', term)));
      Finder remove(String term) =>
          find.byKey(ValueKey(('history-remove', term)));
      const first = '夜色里的灯', second = '海岸线上的合唱团', last = '第一张唱片';
      expect(
        tester.getTopLeft(chip(last)).dy,
        greaterThan(tester.getTopLeft(chip(first)).dy),
      );
      final field = find.byKey(const ValueKey('search-input'));
      final submit = find.byKey(const ValueKey('search-submit'));
      expect(
        tester.getRect(submit).left,
        greaterThan(tester.getRect(field).right),
      );
      expect(
        tester.getRect(field).bottom,
        lessThan(tester.getRect(chip(first)).top),
      );

      await tester.tap(find.text('批量管理'));
      await tester.pumpAndSettle();
      await tester.tap(chip(first));
      await tester.tap(chip(second));
      await tester.pumpAndSettle();
      await tester.tap(find.text('删除所选（2）'));
      await tester.pumpAndSettle();
      expect(chip(first), findsNothing);
      expect(chip(second), findsNothing);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      await tester.tap(remove('没有名字的岛屿'));
      await tester.pumpAndSettle();
      expect(chip('没有名字的岛屿'), findsNothing);
      await tester.tap(chip(last));
      await tester.pumpAndSettle();
      expect(backend.terms, [last]);
      await tester.enterText(field, '浮光');
      await tester.pump();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(backend.terms, [last, '浮光']);
      expect(tester.takeException(), isNull);
    },
  );

  test('cache stores complete authorized audio once and scopes reuse to the session', () async {
    final directory = await scratch();
    final track = fixtureTracks.first;
    const bytes = [23, 45, 67, 89];
    var session = 'one', calls = 0, downloads = 0;
    bool trial = false, truncated = false;
    final cache = MediaCache(
      directory,
      (endpoint, args) async {
        calls++;
        expect(endpoint, NeteaseEndpoint.songDownloadUrlV1);
        expect(args['id'], track.remoteId);
        return ok({
          'data': {
            'code': 200,
            'url': 'https://m8.music.126.net/a.mp3',
            'id': int.parse(track.remoteId),
            'level': args['level'],
            'type': 'mp3',
            'size': bytes.length,
            if (trial) 'freeTrialInfo': {'start': 0, 'end': 30},
          },
        });
      },
      scope: () => session,
      client: MockClient((request) async {
        downloads++;
        expect(request.followRedirects, isFalse);
        return http.Response.bytes(
          truncated ? bytes.take(1).toList() : bytes,
          200,
        );
      }),
    );
    addTearDown(cache.close);
    final both = await Future.wait([
      cache.store(track, 'standard'),
      cache.store(track, 'standard'),
    ]);
    expect(both.first.path, both.last.path);
    expect(await both.first.readAsBytes(), bytes);
    expect(await cache.size(), bytes.length);
    expect(await cache.cached(track, 'standard'), isNotNull);
    expect(await cache.cached(track, 'lossless'), isNull);
    expect(calls, 1);
    expect(downloads, 1);

    session = 'two';
    expect(await cache.cached(track, 'standard'), isNull);
    trial = true;
    await expectLater(
      cache.store(track, 'standard'),
      throwsA(isA<FeatureFailure>()),
    );
    expect(downloads, 1);
    trial = false;
    truncated = true;
    await expectLater(
      cache.store(track, 'standard'),
      throwsA(isA<FeatureFailure>()),
    );
    expect(await cache.cached(track, 'standard'), isNull);
    await cache.setLimit(MediaCache.limits.first);
    final reopened = MediaCache(directory, cache.call);
    addTearDown(reopened.close);
    await reopened.restoreLimit();
    expect(reopened.limit, MediaCache.limits.first);
    await cache.clear();
    expect(await cache.size(), 0);
  });
}
