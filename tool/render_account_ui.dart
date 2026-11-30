import 'dart:convert';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/ui/cloud_art.dart';
import 'package:aonia/ui/playlist_tools.dart';
import 'package:aonia/ui/profile_card.dart';
import 'package:aonia/ui/sidebar_chrome.dart';
import 'package:aonia/ui/social_profile.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/io_client.dart';

class _Network extends HttpOverrides {
  HttpClient open() =>
      super.createHttpClient(null)
        ..connectionTimeout = const Duration(seconds: 10);
}

class _NoPlayback implements AudioOutput {
  @override
  Stream<PlaybackPhase> get phase => const Stream.empty();
  @override
  Stream<Duration> get position => const Stream.empty();
  @override
  Stream<Duration> get duration => const Stream.empty();
  @override
  Future<void> close() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('read-only UI inspection');
}

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('real account paints profile and playlist images', (
    tester,
  ) async {
    final directory = Directory(Platform.environment['AONIA_UI_REPORT']!);
    final summary = <String, dynamic>{};
    Future<void> report() =>
        File.fromUri(directory.uri.resolve('pixels.json'))
            .writeAsString(jsonEncode(summary));
    final network = _Network();
    debugNetworkImageHttpClientProvider = network.open;
    addTearDown(() => debugNetworkImageHttpClientProvider = null);
    final music =
        NeteaseMusic(offline: false, httpClient: IOClient(network.open()))
          ..restoreSession(
            Map<String, String>.from(
              jsonDecode(Platform.environment['AONIA_READONLY_SESSION']!),
            ),
          );
    final api = SocialApi(music.call);
    final live = await tester.runAsync(() async {
      final library = await api.accountPlaylists();
      final profile = await api.profile(library.viewer!.id);
      expect(profile.id, library.viewer!.id);
      final decoration = await api.decoration(profile.id);
      return (
        library: library,
        custom:
            decoration?.background ?? profile.cover ?? library.viewer?.cover,
      );
    });
    expect(live, isNotNull);
    final data = live!.library;
    final expectsCustom = live.custom != null;
    summary['accountLists'] = data.lists.length;
    await tester.runAsync(report);
    final studio = StudioController(
      NativeStudio(directory, _NoPlayback(), online: () => music),
    );
    await tester.runAsync(() => studio.library);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1240, 920);
    await tester.binding.setSurfaceSize(const Size(1240, 920));
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      CupertinoApp(
        home: Row(
          children: [
            SizedBox(
              width: 230,
              child: Column(
                children: [
                  SizedBox(
                    height: 58,
                    child: SidebarAccount(
                      studio: studio,
                      onProfile: () {},
                      selected: false,
                    ),
                  ),
                  Expanded(child: PlaylistSidebar(studio: studio)),
                ],
              ),
            ),
            Expanded(child: ProfilePage(studio: studio, embedded: true)),
          ],
        ),
      ),
    );
    final cover = find.byWidgetPredicate(
      (widget) =>
          widget is CloudArt &&
          widget.key is ValueKey &&
          (widget.key as ValueKey).value.toString().startsWith(
            'profile-cover-',
          ),
    );
    bool painted(Finder parent) => tester
        .widgetList<RawImage>(
          find.descendant(of: parent, matching: find.byType(RawImage)),
        )
        .any(
          (raw) =>
              raw.image != null &&
              raw.image!.width > 1 &&
              raw.image!.height > 1,
        );
    final ambient = find.byKey(const ValueKey('profile-ambient-background'));
    bool correctBackground() => expectsCustom
        ? painted(cover) && ambient.evaluate().isEmpty
        : cover.evaluate().isEmpty && painted(ambient);
    int listImages() => data.lists
        .where(
          (list) => painted(find.byKey(ValueKey('sidebar-list-${list.id}'))),
        )
        .length;
    for (var attempt = 0; attempt < 150; attempt++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      if (correctBackground() &&
          painted(find.byKey(const ValueKey('sidebar-account'))) &&
          listImages() >= data.lists.length.clamp(0, 12)) {
        break;
      }
    }
    summary['profileBackground'] = expectsCustom ? 'custom' : 'avatar-ambient';
    summary['backgroundPainted'] = correctBackground();
    summary['sidebarAvatarPainted'] = painted(
      find.byKey(const ValueKey('sidebar-account')),
    );
    summary['visiblePlaylistImagesPainted'] = listImages();
    summary['profileCardMounted'] =
        find.byType(ProfileCard).evaluate().length == 1;
    await tester.runAsync(report);
    expect(summary['backgroundPainted'], true);
    expect(summary['sidebarAvatarPainted'], true);
    expect(listImages(), greaterThanOrEqualTo(data.lists.length.clamp(0, 12)));
    expect(find.byType(ProfileCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    studio.dispose();
    await tester.pump(const Duration(milliseconds: 200));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
