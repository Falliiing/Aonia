import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../api/netease.dart';

class AtomicStore {
  AtomicStore(this.file);
  final File file;
  Future<void> _writes = Future.value();
  Future<void> get settled => _writes;

  Future<void> write(Uint8List? bytes) {
    final next = _writes.then((_) async {
      if (bytes == null) {
        if (await file.exists()) await file.delete();
        return;
      }
      await file.parent.create(recursive: true);
      final stage = File('${file.path}.new');
      await stage.writeAsBytes(bytes, flush: true);
      await stage.rename(file.path);
    });
    _writes = next.catchError((Object _) {});
    return next;
  }
}

class SessionVault {
  SessionVault(Directory directory)
    : store = AtomicStore(
        File.fromUri(directory.uri.resolve('account.sealed')),
      );
  final AtomicStore store;
  static const channel = MethodChannel('aonia/account-protection');
  String? _last;
  Future<void> _pending = Future.value();

  Future<Uint8List> _protect(String method, Uint8List bytes) async =>
      (await channel.invokeMethod<Uint8List>(method, bytes))!;

  Future<void> attach(NeteaseMusic client) async {
    if (await store.file.exists()) {
      try {
        final clear = await _protect('open', await store.file.readAsBytes());
        final data = jsonDecode(utf8.decode(clear));
        if (data is Json) client.restoreSnapshot(data);
      } on PlatformException {
        // A restored backup or OS key reset cannot authenticate this device.
      } on FormatException {
        // A damaged snapshot must not prevent starting the public client.
      }
      if (client.sessionSnapshot.isEmpty) await store.write(null);
    }
    _last = jsonEncode(client.sessionSnapshot);
    client.persistSession = save;
  }

  Future<void> save(Json value) {
    final encoded = jsonEncode(value);
    if (_last == encoded) return _pending;
    _last = encoded;
    final task = _pending.catchError((Object _) {}).then((_) async {
      await store.write(
        value.isEmpty ? null : await _protect('seal', utf8.encode(encoded)),
      );
    });
    return _pending = task.catchError((Object error) {
      if (_last == encoded) _last = null;
      throw const FileSystemException('无法安全保存登录状态');
    });
  }
}
