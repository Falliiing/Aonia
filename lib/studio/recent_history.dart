import 'dart:convert';
import 'dart:io';

import '../features/social.dart';
import 'storage.dart';

class RecentHistory {
  RecentHistory([this.directory]);
  final Directory? directory;
  final _accounts = <String, Future<Map<String, int>>>{};
  final _plays = <String, Future<Map<String, int>>>{};
  Future<void> _pending = Future.value();
  Future<void> get settled => _pending;

  AtomicStore? _store(String uid, {bool plays = false}) {
    if (socialId(uid) == null) throw ArgumentError.value(uid, 'uid');
    final root = directory;
    return root == null
        ? null
        : AtomicStore(
            File.fromUri(
              root.uri.resolve('${plays ? 'plays' : 'history'}-$uid.json'),
            ),
          );
  }

  Future<Map<String, int>> _read(String uid, {bool plays = false}) =>
      (plays ? _plays : _accounts).putIfAbsent(uid, () async {
        final store = _store(uid, plays: plays);
        if (store == null || !await store.file.exists()) return {};
        try {
          final data = jsonDecode(await store.file.readAsString());
          return data is Map
              ? {
                  for (final item in data.entries)
                    if (socialId(item.key) != null && item.value is int)
                      item.key as String: item.value as int,
                }
              : {};
        } on FormatException {
          return {};
        }
      });

  Future<List<HeardTrack>> visible(String uid, List<HeardTrack> source) async {
    await _pending;
    final removed = await _read(uid);
    final plays = await _read(uid, plays: true);
    return [
      for (final row in source)
        if (!removed.containsKey(row.track.remoteId) ||
            row.time > removed[row.track.remoteId]!)
          if (plays[row.track.remoteId] case final int local
              when row.count == null)
            HeardTrack(row.track, row.time, null, local)
          else
            row,
    ];
  }

  Future<void> played(String uid, String song) {
    if (socialId(uid) == null || socialId(song) == null) return Future.value();
    final task = _pending.then((_) async {
      final previous = await _read(uid, plays: true);
      final next = {...previous, song: (previous[song] ?? 0) + 1};
      await _store(uid, plays: true)?.write(utf8.encode(jsonEncode(next)));
      _plays[uid] = Future.value(next);
    });
    _pending = task.catchError((Object _) {});
    return task;
  }

  Future<void> remove(String uid, HeardTrack row) => removeMany(uid, [row]);
  Future<void> removeMany(String uid, List<HeardTrack> rows) {
    final task = _pending.then((_) async {
      final previous = await _read(uid);
      final next = {
        ...previous,
        for (final row in rows)
          row.track.remoteId: row.time > 0
              ? row.time
              : DateTime.now().millisecondsSinceEpoch,
      };
      await _store(uid)?.write(utf8.encode(jsonEncode(next)));
      _accounts[uid] = Future.value(next);
    });
    _pending = task.catchError((Object _) {});
    return task;
  }
}
