import 'dart:convert';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/features/service.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/studio/track.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as image;

import 'live_mutations.dart';

Future<void> main(List<String> arguments) async {
  final writable =
      arguments.length == 2 && arguments.last == '--reversible-writes';
  final inspectUi = arguments.length == 2 && arguments.last == '--inspect-ui';
  if (arguments.length != 1 && !writable && !inspectUi) {
    throw ArgumentError('需要一个新的临时输出目录；写入测试必须显式添加 --reversible-writes');
  }
  final directory = Directory(arguments.first).absolute;
  if (await directory.exists()) throw StateError('输出目录已存在');
  await directory.create(recursive: true);
  final picture = File.fromUri(directory.uri.resolve('login.png'));
  final report = File.fromUri(directory.uri.resolve('status.json'));
  final music = NeteaseMusic(
    offline: false,
    timeout: const Duration(seconds: 12),
  );
  final checks = <String, dynamic>{};
  Future<void> record(String state, [String? reason]) => report.writeAsString(
    jsonEncode({
      'state': state,
      'updated': DateTime.now().toUtc().toIso8601String(),
      'reason': ?reason,
      'checks': checks,
    }),
    flush: true,
  );
  try {
    await record('requesting');
    final auth = AccountFlow(music.call);
    final ticket = await auth.start();
    final first = await auth.check(ticket.key);
    if (first != QrPhase.waiting && first != QrPhase.scanned) {
      await record('unavailable', first.label);
      return;
    }
    await picture.writeAsBytes(ticket.image, flush: true);
    await record(first.name);
    final deadline = DateTime.now().add(const Duration(minutes: 4));
    var failures = 0;
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(seconds: 3));
      QrPhase phase;
      try {
        phase = await auth.check(ticket.key);
        failures = 0;
      } on FeatureFailure {
        if (++failures >= 3) rethrow;
        continue;
      }
      if (phase == QrPhase.expired) {
        await record('expired');
        return;
      }
      if (phase != QrPhase.authorized) {
        await record(phase.name);
        continue;
      }
      await record('authorized');
      Future<FeatureReply> check(
        String name,
        Future<Json> Function() request,
      ) async {
        final result = FeatureReply(await request());
        checks[name] = {
          'status': result.envelope['status'],
          'code': result.code,
          'ok': result.ok,
        };
        await record('testing');
        return result;
      }

      final account = await check('login/status', music.operations.loginStatus);
      final data = account.data;
      final profile = data is Map ? data['profile'] : null;
      final uid = profile is Map ? profile['userId'] : null;
      if (!account.ok || uid == null || uid == 0) {
        await record('not_authenticated', '没有收到有效的账号会话');
        return;
      }
      if (inspectUi) {
        final social = SocialApi(music.call);
        for (final probe in <String, Future<int> Function()>{
          'privateFmSongs': () async => (await social.privateFm()).length,
          'cloudTracksOnFirstPage': () async =>
              (await social.cloudTracks(0)).items.length,
          'recentSongs': () async => (await social.recentTracks()).items.length,
        }.entries) {
          try {
            checks[probe.key] = await probe.value();
          } catch (error) {
            checks[probe.key] = {
              'ok': false,
              'errorType': error.runtimeType.toString(),
            };
            exitCode = 1;
          }
        }
        Future<bool> decodes(String? source) async {
          if (source == null) return false;
          try {
            final reply = await http
                .get(Uri.parse(source), headers: cloudImageHeaders)
                .timeout(const Duration(seconds: 10));
            return reply.statusCode == 200 &&
                image.decodeImage(reply.bodyBytes) != null;
          } catch (_) {
            return false;
          }
        }

        try {
          final user = await social.profile('$uid');
          checks['profileIdentityMatches'] = user.id == '$uid';
          checks['primaryProfileBackgroundDecodes'] = await decodes(user.cover);
          final chunk = await social.playlists('$uid', 0);
          checks['playlistPageReturned'] = chunk.items.length;
          checks['primaryPlaylistThumbnailDecodes'] = await decodes(
            cloudThumbnail(chunk.items.firstOrNull?.cover, 96),
          );
        } catch (_) {
          checks['artProbeFailed'] = true;
        }
        await record('checking_account_widgets');
        final sdk = File(Platform.resolvedExecutable)
            .parent
            .parent
            .parent
            .parent;
        final flutter = File.fromUri(
          sdk.uri.resolve(Platform.isWindows ? 'flutter.bat' : 'flutter'),
        );
        final run = await Process.run(
          flutter.path,
          ['test', '--no-pub', 'tool/render_account_ui.dart'],
          environment: {
            'AONIA_READONLY_SESSION': jsonEncode(music.sessionCookies),
            'AONIA_UI_REPORT': directory.path,
          },
          runInShell: Platform.isWindows,
        );
        checks['authenticatedWidgetRun'] = run.exitCode == 0;
        if (run.exitCode != 0) exitCode = 1;
      }
      final playlists = await check(
        'user/playlist',
        () => music.operations.userPlaylist({'uid': '$uid', 'limit': 3}),
      );
      final listing = playlists.body is Map ? playlists.body['playlist'] : null;
      checks['user/playlist']['returnedList'] = listing is List;
      if (listing is List &&
          listing.isNotEmpty &&
          listing.first is Map &&
          listing.first['id'] != null) {
        await check(
          'playlist/track/all',
          () => music.playlistTracks('${listing.first['id']}', limit: 1),
        );
      }
      final found = await check(
        'cloudsearch',
        () => music.searchSongs('晴天', limit: writable ? 8 : 1),
      );
      final songs = found.tracks(NeteaseEndpoint.cloudsearch);
      if (songs.isNotEmpty) {
        final id = songs.first.remoteId;
        await check(
          'song/detail',
          () => music.operations.songDetail({'ids': id}),
        );
        await check('lyric', () => music.lyrics(id));
        final play = await check('song/url/v1', () => music.playbackUrl(id));
        final entry = play.data is List && play.data.isNotEmpty
            ? play.data.first
            : null;
        checks['song/url/v1']['authorizedUrlReturned'] =
            entry is Map &&
            entry['url'] is String &&
            (entry['url'] as String).isNotEmpty;
      }
      if (writable) {
        checks['reversibleWrites'] = await verifyReversibleWrites(
          music: music,
          uid: '$uid',
          candidates: songs.map((track) => track.remoteId).toList(),
          check: check,
          title: 'Aonia 联调 ${DateTime.now().millisecondsSinceEpoch}',
        );
      }
      await record('finished');
      return;
    }
    await record('expired');
  } on FeatureFailure catch (error) {
    await record('failed', error.message);
    exitCode = 1;
  } catch (error) {
    await record('failed', '${error.runtimeType}');
    exitCode = 1;
  } finally {
    music.close();
  }
}
