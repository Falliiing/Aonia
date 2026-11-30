import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aonia/features/service.dart';
import 'package:aonia/features/social.dart';
import 'package:aonia/studio/backend.dart';
import 'package:aonia/studio/controller.dart';
import 'package:aonia/studio/lyrics.dart';
import 'package:aonia/ui/floating_player.dart';
import 'package:aonia/ui/window_chrome.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

@pragma('vm:entry-point')
void floatingMain() {
  WidgetsFlutterBinding.ensureInitialized();
  final location = Platform.environment['AONIA_FLOAT_TEST_DIR'];
  final lines = location == null
      ? null
      : File.fromUri(
          Directory(location).absolute.uri.resolve('line-indices.txt'),
        );
  runApp(
    FloatingPlayerApp(
      onLinePresented: lines == null
          ? null
          : (index) =>
                lines.writeAsStringSync('$index\n', mode: FileMode.append),
    ),
  );
}

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  if (args.length != 2 ||
      !{'public', 'login', 'restore', 'background'}.contains(args.first)) {
    exit(2);
  }
  final directory = Directory(args.last).absolute;
  final marker = File.fromUri(directory.uri.resolve('probe.json'));
  if (args.first == 'restore' ? !marker.existsSync() : directory.existsSync()) {
    exit(2);
  }
  directory.createSync(recursive: true);
  final key = GlobalKey();
  runApp(
    CupertinoApp(
      home: Center(key: key, child: const Text('Aonia · 只读验收')),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final result = <String, dynamic>{};
    final qr = File.fromUri(directory.uri.resolve('login.png'));
    final storage = Directory.fromUri(directory.uri.resolve('profile/'));
    Future<void> record(String state) => marker.writeAsString(
      jsonEncode({'state': state, ...result}),
      flush: true,
    );
    final native = await openStudio(storage: storage);
    final studio = StudioController(native);
    var success = false;
    try {
      await studio.initialize();
      final social = SocialApi(native.runFeature);
      if (args.first == 'restore') {
        result['authenticatedAfterRestart'] = await social.me() != null;
        result['lastSongRestoredPaused'] =
            studio.current != null &&
            !studio.playing &&
            studio.timeline.value.position >= const Duration(seconds: 5);
        result['queueModeRestored'] = studio.mode == QueueMode.repeatAll;
        success = result.values.every((value) => value == true);
      } else {
        if (args.first == 'login') {
          final auth = AccountFlow(native.runFeature);
          for (var attempt = 0; attempt < 6; attempt++) {
            final ticket = await auth.start();
            await qr.writeAsBytes(ticket.image, flush: true);
            await record('waiting');
            var phase = QrPhase.waiting;
            while (phase == QrPhase.waiting || phase == QrPhase.scanned) {
              await Future<void>.delayed(const Duration(seconds: 3));
              phase = await auth.check(ticket.key);
              if (phase == QrPhase.scanned) await record('scanned');
            }
            if (phase == QrPhase.authorized) break;
          }
          if (await social.me() == null) throw StateError('not_authenticated');
          result['privateFmReturned'] = (await social.privateFm()).isNotEmpty;
          result['sealedSessionWritten'] = await File.fromUri(
            storage.uri.resolve('account.sealed'),
          ).exists();
        }
        await record('testing_player');
        await studio.setVolume(0);
        final candidates = await native.searchCloud('晴天');
        for (final track in candidates.take(6)) {
          await studio.play(track, candidates);
          if (studio.playing) break;
        }
        if (studio.current == null) throw StateError('no_playable_track');
        await studio.toggle(studio.current!, studio.queue);
        await studio.seek(const Duration(seconds: 8));
        studio.setMode(QueueMode.repeatAll);
        await studio.flush();
        final context = key.currentContext!;
        if (!context.mounted) throw StateError('window_closed');
        result['nativeFloatingFirstFrame'] = await FloatingBridge.open(
          context,
          studio,
        );
        result['oneAudioSession'] = !studio.playing && studio.current != null;
        if (args.first == 'background') {
          if (Platform.environment['AONIA_FLOAT_TEST_DIR'] != directory.path ||
              result['nativeFloatingFirstFrame'] != true) {
            throw StateError('no observation directory or window');
          }
          final observed = File.fromUri(
            directory.uri.resolve('line-indices.txt'),
          );
          List<int> indices() => observed.existsSync()
              ? observed.readAsLinesSync().map(int.parse).toList()
              : [];
          final lines = parseLyrics(await studio.lyricsFor(studio.current!));
          final total = studio.timeline.value.total;
          final start = List.generate(lines.length, (index) => index)
              .firstWhere(
                (index) =>
                    index > 0 &&
                    index + 2 < lines.length &&
                    lines[index].time != null &&
                    lines[index].time! > const Duration(seconds: 2) &&
                    lines[index + 2].time! < total &&
                    lines[index + 2].time! - lines[index].time! <
                        const Duration(seconds: 10) &&
                    lines[index + 1].time! > lines[index].time! &&
                    lines[index + 2].time! > lines[index + 1].time!,
              );
          await studio.seek(
            lines[start].time! + const Duration(milliseconds: 50),
          );
          await windowChannel.invokeMethod('minimize');
          await Future<void>.delayed(const Duration(milliseconds: 600));
          final baseline = indices().length;
          await studio.toggle(studio.current!, studio.queue);
          for (
            var attempt = 0;
            attempt < 80 &&
                !indices().skip(baseline).any((index) => index >= start + 2);
            attempt++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 200));
          }
          result['mainWindowHidden'] =
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.hidden ||
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.paused;
          result['paintedNextTwoLinesWhileHidden'] = indices()
              .skip(baseline)
              .toSet()
              .containsAll([start + 1, start + 2]);
          await studio.toggle(studio.current!, studio.queue);
          await Future<void>.delayed(const Duration(milliseconds: 300));
          final held = studio.timeline.value.position;
          await Future<void>.delayed(const Duration(milliseconds: 1100));
          result['pausedClockIsStable'] =
              (studio.timeline.value.position - held).abs() <
              const Duration(milliseconds: 100);
          await studio.seek(
            lines[start].time! + const Duration(milliseconds: 50),
          );
          for (
            var attempt = 0;
            attempt < 15 && indices().lastOrNull != start;
            attempt++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 120));
          }
          result['paintedBackwardSeek'] = indices().lastOrNull == start;
        }
        success = result.values.every((value) => value == true);
      }
      await record(success ? 'passed' : 'failed');
    } catch (error) {
      result['errorType'] = error.runtimeType.toString();
      await record('failed');
    } finally {
      FloatingBridge.release(studio);
      studio.dispose();
      await native.memory!.store.settled;
      if (await qr.exists()) await qr.delete();
      if (args.first == 'restore' || !success) {
        final sealed = File.fromUri(storage.uri.resolve('account.sealed'));
        if (await sealed.exists()) await sealed.delete();
      }
      exit(success ? 0 : 1);
    }
  });
}
