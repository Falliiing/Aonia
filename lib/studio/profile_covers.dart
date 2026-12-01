import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../features/social.dart';
import 'storage.dart';

class ProfileCovers {
  ProfileCovers(this.directory);
  final Directory? directory;
  static const maxBytes = 20 * 1024 * 1024;
  final _stores = <String, AtomicStore>{};
  final _memory = <String, Uint8List>{};

  AtomicStore? _store(String uid) {
    if (socialId(uid) == null) throw ArgumentError.value(uid, 'uid');
    final root = directory;
    if (root == null) return null;
    return _stores.putIfAbsent(
      uid,
      () => AtomicStore(
        File.fromUri(root.uri.resolve('profile-covers/$uid.png')),
      ),
    );
  }

  Future<Uint8List?> read(String uid) async {
    final store = _store(uid);
    if (store == null) return _memory[uid];
    await store.settled;
    if (!await store.file.exists() || await store.file.length() > maxBytes) {
      return null;
    }
    return store.file.readAsBytes();
  }

  Future<void> set(String uid, Uint8List? bytes) async {
    final store = _store(uid);
    final png = bytes == null ? null : await _still(bytes);
    if (store != null) {
      await store.write(png);
    } else if (png == null) {
      _memory.remove(uid);
    } else {
      _memory[uid] = png;
    }
  }

  static Future<Uint8List> _still(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const FormatException('请选择 20 MB 以内的图片');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        if (descriptor.width * descriptor.height > 64 * 1024 * 1024) {
          throw const FormatException('图片尺寸过大');
        }
        final scale = math.min(
          1.0,
          2048 / math.max(descriptor.width, descriptor.height),
        );
        final codec = await descriptor.instantiateCodec(
          targetWidth: math.max(1, (descriptor.width * scale).round()),
          targetHeight: math.max(1, (descriptor.height * scale).round()),
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final data = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (data == null) throw const FormatException('无法读取图片');
            return Uint8List.sublistView(data);
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}
