import 'dart:io';

import 'package:aonia/library/local_music_library.dart';
import 'package:aonia/library/local_player.dart';
import 'package:flutter_test/flutter_test.dart';

class _Output implements AudioOutput {
  @override
  Future<void> setVolume(double value) async {}
  final calls = <String>[];
  @override
  Stream<PlaybackPhase> get phase => const Stream.empty();
  @override
  Stream<Duration> get position => const Stream.empty();
  @override
  Stream<Duration> get duration => const Stream.empty();
  @override
  Future<void> playFile(File file) async {
    calls.add('play:${await file.readAsString()}');
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
  }

  @override
  Future<void> resume() async {
    calls.add('resume');
  }

  @override
  Future<void> seek(Duration position) async {
    calls.add('seek:${position.inMilliseconds}');
  }

  @override
  Future<void> close() async {
    calls.add('close');
  }
}

void main() {
  test('picker cancellation and imports; native output receives local files and serialized controls', () async {
    final directory = await Directory.systemTemp.createTemp('aonia-player-');
    addTearDown(() => directory.delete(recursive: true));
    final output = _Output();
    var selection = <AudioImport>[];
    final player = LocalPlayer(
      LocalMusicLibrary(directory),
      output,
      () async => selection,
    );
    addTearDown(player.close);
    expect(await player.importSelection(), isEmpty);
    await Future.wait([
      player.pause(),
      player.seek(Duration.zero),
      player.resume(),
    ]);
    expect(output.calls, isEmpty);
    selection = [
      for (final title in ['a', 'b'])
        AudioImport('$title.mp3', () => Stream.value(title.codeUnits)),
    ];
    final tracks = await player.importSelection();
    await Future.wait([
      player.play(tracks.first),
      player.play(tracks.last),
      player.pause(),
      player.seek(const Duration(seconds: -1)),
      player.resume(),
    ]);
    expect(output.calls, ['play:a', 'play:b', 'pause', 'seek:0', 'resume']);
    expect(player.current!.id, tracks.last.id);
    await File.fromUri((await player.library.audioUri(tracks.first))!).delete();
    await expectLater(
      player.play(tracks.first),
      throwsA(isA<FileSystemException>()),
    );
    expect(player.current!.id, tracks.last.id);
    await player.play(tracks.last);
    await Future.wait([player.close(), player.close()]);
    expect(output.calls.where((action) => action == 'close'), hasLength(1));
    expect(player.current, isNull);
    await expectLater(player.play(tracks.last), throwsStateError);
    await expectLater(player.importSelection(), throwsStateError);
  });
}
