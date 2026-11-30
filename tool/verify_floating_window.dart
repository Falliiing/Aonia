import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aonia/api/netease.dart';
import 'package:aonia/studio/lyrics.dart';
import 'package:aonia/studio/track.dart';
import 'package:aonia/ui/floating_wire.dart';

Future<void> main(List<String> args) async {
  if (!Platform.isWindows || args.isEmpty || args.length > 2) {
    throw ArgumentError(
      'dart run tool/verify_floating_window.dart <release exe> [seconds per theme]',
    );
  }
  final executable = File(args.first).absolute;
  final hold = args.length == 1 ? 8 : int.parse(args[1]);
  if (!executable.existsSync() || hold < 3) {
    throw ArgumentError('Invalid EXE or duration');
  }
  final service = NeteaseMusic(offline: false);
  try {
    const id = '186016';
    final detail = await service.call(NeteaseEndpoint.songDetail, {'ids': id});
    final track = StudioTrack.fromCloud(
      (detail['body']['songs'] as List).first,
    )!;
    final lyrics = parseLyrics(
      (await service.lyrics(id))['body']['lrc']['lyric'],
    );
    if (lyrics.length < 3) throw StateError('Expected timed public lyrics');
    for (final theme in ['light', 'dark']) {
      final child = await Process.start(executable.path, [
        '--aonia-floating-player',
        '$pid',
      ]);
      final ready = Completer<void>();
      int? earlyExit;
      final finished = child.exitCode.then((code) {
        earlyExit = code;
        if (!ready.isCompleted) {
          ready.completeError(StateError('Exit before first frame: $code'));
        }
        return code;
      });
      child.stderr.drain<void>().ignore();
      child.stdin.encoding = utf8;
      child.stdin.done.ignore();
      final messages = playerPackets(child.stdout).listen((packet) {
        if (packet['type'] == 'ready' && !ready.isCompleted) ready.complete();
      });
      try {
        child.stdin.writeln(
          playerPacket({
            'type': 'state',
            'track': track.id,
            'title': track.title,
            'artist': track.credit,
            'art': track.art,
            'playing': true,
            'brightness': theme,
            'active': 0,
            'loaded': true,
            'lyrics': [
              for (final line in lyrics) [line.time?.inMilliseconds, line.text],
            ],
          }),
        );
        await ready.future.timeout(const Duration(seconds: 15));
        stdout.writeln('$theme: first frame, pid ${child.pid}');
        for (var second = 0; second < hold; second++) {
          await Future<void>.delayed(const Duration(seconds: 1));
          if (earlyExit != null) {
            throw StateError('Unexpected exit during playback: $earlyExit');
          }
          child.stdin.writeln(
            playerPacket({
              'type': 'cursor',
              'track': track.id,
              'active': (second + 1) % lyrics.length,
            }),
          );
        }
        await child.stdin.close();
        final code = await finished.timeout(const Duration(seconds: 7));
        if (code != 0) throw StateError('Unclean exit on parent EOF: $code');
        stdout.writeln(
          '$theme: $hold cursor changes, clean exit on parent EOF',
        );
      } finally {
        if (earlyExit == null) child.kill();
        await messages.cancel();
      }
    }
  } finally {
    service.close();
  }
}
