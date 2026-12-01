import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../features/social.dart';
import 'storage.dart';

class ThreadReads {
  ThreadReads(this.directory);
  final Directory? directory;
  final accounts = <String, Future<Map<String, String>>>{};
  Future<void> _pending = Future.value();
  File _file(String uid) =>
      File.fromUri(directory!.uri.resolve('read-$uid.json'));
  Future<Map<String, String>> _load(String uid) =>
      accounts.putIfAbsent(uid, () async {
        if (directory == null || !await _file(uid).exists()) return {};
        try {
          return Map<String, String>.from(
            jsonDecode(await _file(uid).readAsString()) as Map,
          );
        } on FormatException {
          return {};
        } on TypeError {
          return {};
        }
      });
  String _digest(String stamp) => sha256.convert(utf8.encode(stamp)).toString();
  Future<SocialPage<SocialThread>> apply(
    String uid,
    SocialPage<SocialThread> page,
  ) async {
    if (socialId(uid) == null) return page;
    await _pending;
    final marks = await _load(uid);
    return SocialPage([
      for (final row in page.items)
        if (row.unread > 0 && marks[row.peer.id] == _digest(row.stamp))
          SocialThread(row.peer, row.preview, 0, row.stamp)
        else
          row,
    ], next: page.next);
  }

  Future<void> mark(String uid, SocialThread row) {
    if (socialId(uid) == null || row.unread == 0) return Future.value();
    final task = _pending.then((_) async {
      final marks = await _load(uid);
      marks[row.peer.id] = _digest(row.stamp);
      if (directory != null) {
        await AtomicStore(_file(uid)).write(utf8.encode(jsonEncode(marks)));
      }
    });
    _pending = task.catchError((Object _) {});
    return task;
  }
}
