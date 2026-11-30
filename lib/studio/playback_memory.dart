import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'storage.dart';
import 'stream_options.dart';
import 'track.dart';

enum QueueMode {
  sequential('顺序播放'),
  repeatOne('单曲循环'),
  repeatAll('歌单循环'),
  shuffle('随机播放');

  const QueueMode(this.label);
  final String label;
}

class PlaybackMemory {
  PlaybackMemory(Directory directory)
    : store = AtomicStore(File.fromUri(directory.uri.resolve('playback.json')));
  final AtomicStore store;
  static const limit = 1000;
  Future<
    ({
      List<StudioTrack> queue,
      StudioTrack? current,
      Duration position,
      QueueMode mode,
      bool fm,
      String quality,
      String effect,
    })?
  >
  read() async {
    try {
      if (!await store.file.exists() ||
          await store.file.length() > 8 * 1024 * 1024) {
        return null;
      }
      final record = jsonDecode(await store.file.readAsString());
      if (record is! Map ||
          record['version'] != 1 ||
          record['tracks'] is! List) {
        return null;
      }
      final tracks = (record['tracks'] as List)
          .take(limit)
          .map(StudioTrack.fromCloud)
          .whereType<StudioTrack>()
          .toList(growable: false);
      final current = tracks
          .where((track) => track.id == record['current'])
          .firstOrNull;
      final milliseconds = int.tryParse('${record['position']}') ?? 0;
      return (
        queue: tracks,
        current: current,
        position: Duration(
          milliseconds: milliseconds.clamp(
            0,
            current?.duration.inMilliseconds ?? 0,
          ),
        ),
        mode:
            QueueMode.values
                .where((mode) => mode.name == record['mode'])
                .firstOrNull ??
            QueueMode.sequential,
        fm: current != null && record['fm'] == true,
        quality: qualityNames.containsKey(record['quality'])
            ? record['quality'] as String
            : 'standard',
        effect: effectNames.containsKey(record['effect'])
            ? record['effect'] as String
            : 'normal',
      );
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(
    List<StudioTrack> queue,
    StudioTrack? current,
    Duration position,
    QueueMode mode,
    bool fm, {
    String quality = 'standard',
    String effect = 'normal',
  }) {
    final index = queue.indexWhere((track) => track.id == current?.id);
    final start = (index - limit ~/ 2).clamp(
      0,
      math.max<int>(0, queue.length - limit),
    );
    return store.write(
      utf8.encode(
        jsonEncode({
          'version': 1,
          'current': current?.id,
          'position': position.inMilliseconds,
          'mode': mode.name,
          'fm': fm,
          'quality': quality,
          'effect': effect,
          'tracks': queue
              .skip(start)
              .take(limit)
              .map((track) => track.toRecord())
              .toList(),
        }),
      ),
    );
  }
}
