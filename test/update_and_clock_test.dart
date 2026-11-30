import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aonia/library/playback_clock.dart';
import 'package:aonia/main.dart';
import 'package:aonia/studio/lyrics.dart';
import 'package:aonia/ui/release_settings.dart';
import 'package:aonia/updates/releases.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/studio_fixture.dart';

class _Preferences implements UpdatePreferences {
  DateTime? deadline;
  String? access;
  @override
  Future<DateTime?> mutedUntil() async => deadline;
  @override
  Future<void> muteUntil(DateTime? value) async => deadline = value;
  @override
  Future<String?> readAccess() async => access;
  @override
  Future<void> writeAccess(String? value) async => access = value;
}

http.Response release(
  String tag, {
  bool draft = false,
  bool prerelease = false,
}) => http.Response(
  jsonEncode({'tag_name': tag, 'draft': draft, 'prerelease': prerelease}),
  200,
);

void main() {
  test('packaged version matches pubspec', () {
    final declared = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1];
    expect(appVersion, declared);
  });
  test(
    'checks only the official stable release, with no credential redirects',
    () async {
      var reply = release('v1.10.0');
      final prefs = _Preferences()..access = 'read-only-test-value';
      final auth = ReleaseUpdates(
        version: '1.9.8',
        preferences: prefs,
        client: MockClient((request) async {
          expect(
            request.url.toString(),
            'https://api.github.com/repos/coferkim/Aonia/releases/latest',
          );
          expect(
            request.headers['Authorization'],
            'Bearer read-only-test-value',
          );
          expect(request.followRedirects, isFalse);
          return reply;
        }),
      );
      addTearDown(auth.dispose);
      expect(await auth.check(), UpdateStatus.available);
      for (final tag in ['v1.9.8', 'v1.9.7']) {
        reply = release(tag);
        expect(await auth.check(), UpdateStatus.current);
      }
      for (final malformed in [
        release('v1.11.0', draft: true),
        release('v1.11.0', prerelease: true),
        release('v1.20.0-rc.1'),
        http.Response('oops', 200),
        http.Response('', 302),
      ]) {
        reply = malformed;
        expect(await auth.check(), UpdateStatus.unavailable);
      }
      for (final status in [401, 403, 404]) {
        reply = http.Response('', status);
        expect(await auth.check(), UpdateStatus.access);
      }
      reply = http.Response('', 403, headers: {'x-ratelimit-remaining': '0'});
      expect(await auth.check(), UpdateStatus.limited);
    },
  );
  test('concurrent checks coalesce and thirty-day reminder persists without blocking manual checks', () async {
    var now = DateTime.utc(2026, 11, 30), requests = 0;
    final tmp = await Directory.systemTemp.createTemp('aonia-reminders-');
    addTearDown(() => tmp.delete(recursive: true));
    ReleaseUpdates install() => ReleaseUpdates(
      preferences: DeviceUpdatePreferences(directory: () async => tmp),
      now: () => now,
      client: MockClient((request) async {
        requests++;
        return release('v9.0.0');
      }),
    );
    final first = install();
    await Future.wait([first.check(), first.check()]);
    expect(requests, 1);
    await first.mute(true);
    first.dispose();
    final again = install();
    addTearDown(again.dispose);
    now = now.add(const Duration(days: 29, hours: 23));
    expect(await again.check(), UpdateStatus.available);
    expect(again.muted, isTrue);
    expect(await again.check(manual: true), UpdateStatus.available);
    now = now.add(const Duration(hours: 1));
    expect(again.muted, isFalse);
    await again.mute(true);
    await again.mute(false);
    expect(await again.preferences.mutedUntil(), isNull);
  });
  testWidgets(
    'launch prompts once for a newer release; muted launches are quiet; settings still checks',
    (tester) async {
      var requests = 0;
      final prefs = _Preferences(), backend = TestStudio();
      final model = ReleaseUpdates(
        preferences: prefs,
        client: MockClient((request) async {
          requests++;
          return release('v9.1.0');
        }),
      );
      addTearDown(model.dispose);
      await tester.pumpWidget(
        AoniaApp(connect: () async => backend, updates: model),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('release-snooze')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('release-snooze')));
      await tester.pumpAndSettle();
      expect(model.muted, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        AoniaApp(connect: () async => TestStudio(), updates: model),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('release-snooze')), findsNothing);
      expect(requests, 2);
      await tester.tap(find.byKey(const ValueKey('app-settings')));
      await tester.pumpAndSettle();
      final check = find.byKey(const ValueKey('check-release'));
      final settingsScroll = find
          .ancestor(of: find.text('显示模式'), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(check, 200, scrollable: settingsScroll);
      await tester.tap(check);
      await tester.pumpAndSettle();
      expect(requests, 3);
      expect(find.text('有新版本 9.1.0'), findsOneWidget);
      var opened = 0;
      const channel = MethodChannel('aonia/window');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        expect(call.method, 'openReleases');
        opened++;
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final action = find.text('查看新版');
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(find.byType(ReleaseSettings), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  test('native clock keeps sampling without frames; paused or stale reads never undo a seek', () async {
    final deferred = Completer<Duration?>();
    var reads = 0;
    final positions = <Duration>[];
    final clock = PlaybackClock(
      () async => ++reads == 1 ? deferred.future : Duration(seconds: reads),
      interval: const Duration(milliseconds: 12),
    );
    final subscription = clock.positionStream.listen(positions.add);
    clock.start();
    await clock.stopAndUpdate();
    deferred.complete(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(positions, [const Duration(seconds: 2)]);
    final progressed = clock.positionStream.firstWhere(
      (value) => value.inSeconds >= 5,
    );
    clock.start();
    await progressed.timeout(const Duration(seconds: 2));
    await clock.stopAndUpdate();
    await Future<void>.delayed(Duration.zero);
    final paused = positions.length;
    await Future<void>.delayed(const Duration(milliseconds: 55));
    expect(positions.length, paused);
    await clock.dispose();
    await subscription.cancel();
  });
  test(
    'NetEase word-timed lines preserve repeated lyrics as distinct positions',
    () {
      final lines = parseLyrics(
        '{"t":0,"c":[]}\n[1500,400](1500,200,0)夜(1700,200,0)空\n[3100,100](3100,100,0)夜空',
      );
      expect(lines.map((line) => line.text), ['夜空', '夜空']);
      expect(activeLyric(lines, const Duration(milliseconds: 3099)), 0);
      expect(activeLyric(lines, const Duration(milliseconds: 3100)), 1);
    },
  );
}
