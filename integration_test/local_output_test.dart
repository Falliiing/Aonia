import 'dart:io';
import 'dart:typed_data';

import 'package:aonia/library/local_music_library.dart';
import 'package:aonia/library/local_player.dart';
import 'package:aonia/library/native_audio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native audio engine plays an imported WAV to completion', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    final directory = await Directory.systemTemp.createTemp('aonia-output-');
    final player = LocalPlayer(
      LocalMusicLibrary(directory),
      NativeAudioOutput(),
      () async => [],
    );
    try {
      const samples = 16000;
      final wave = ByteData(44 + samples * 2)
        ..setUint32(0, 0x52494646)
        ..setUint32(4, 36 + samples * 2, Endian.little)
        ..setUint32(8, 0x57415645)
        ..setUint32(12, 0x666d7420)
        ..setUint32(16, 16, Endian.little)
        ..setUint16(20, 1, Endian.little)
        ..setUint16(22, 1, Endian.little)
        ..setUint32(24, 16000, Endian.little)
        ..setUint32(28, 32000, Endian.little)
        ..setUint16(32, 2, Endian.little)
        ..setUint16(34, 16, Endian.little)
        ..setUint32(36, 0x64617461)
        ..setUint32(40, samples * 2, Endian.little);
      final track = await player.library.importAudio(
        'silence.wav',
        () => Stream.value(wave.buffer.asUint8List()),
      );
      final phases = <PlaybackPhase>[];
      final done = player.output.phase.takeWhile((phase) {
        phases.add(phase);
        return phase != PlaybackPhase.completed;
      }).drain<void>();
      await player.play(track);
      await done.timeout(const Duration(seconds: 12));
      expect(
        phases,
        containsAllInOrder([PlaybackPhase.playing, PlaybackPhase.completed]),
      );
      expect(player.current!.id, track.id);
    } finally {
      await player.close();
      await directory.delete(recursive: true);
    }
  });
}
