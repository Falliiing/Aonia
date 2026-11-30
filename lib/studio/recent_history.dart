import 'dart:convert';
import 'dart:io';

import '../features/social.dart';
import 'storage.dart';

class RecentHistory {
  RecentHistory([this.directory]);
  final Directory? directory;
  final _accounts = <String, Future<Map<String, int>>>{};
  Future<void> _pending = Future.value();

  AtomicStore? _store(String uid) {
    if (socialId(uid) == null) throw ArgumentError.value(uid, 'uid');
    final root = directory;
    return root == null
        ? null
        : AtomicStore(File.fromUri(root.uri.resolve('history-$uid.json')));
  }

  Future<Map<String, int>> _read(String uid) =>
      _accounts.putIfAbsent(uid, () async {
        final store = _store(uid);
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
    return [
      for (final row in source)
        if (!removed.containsKey(row.track.remoteId) ||
            row.time > removed[row.track.remoteId]!)
          row,
    ];
  }

  Future<void> remove(String uid, HeardTrack row) {
    final task = _pending.then((_) async {
      final previous = await _read(uid), id = row.track.remoteId;
      final next = {
        ...previous,
        id: row.time > 0 ? row.time : DateTime.now().millisecondsSinceEpoch,
      };
      await _store(uid)?.write(utf8.encode(jsonEncode(next)));
      _accounts[uid] = Future.value(next);
    });
    _pending = task.catchError((Object _) {});
    return task;
  }
}
