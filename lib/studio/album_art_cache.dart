import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import 'track.dart';

class AlbumArtCache {
  AlbumArtCache(Directory library, {http.Client? client})
    : this._(library, client);
  AlbumArtCache._(Directory library, this._client)
    : _directory = Directory.fromUri(
        library.absolute.uri.resolve('album-art/'),
      );
  final Directory _directory;
  http.Client? _client;
  final _loading = <String, Future<Uri?>>{};
  static const _limit = 1024 * 1024, _keep = 192;
  int _writes = 0;
  bool _closed = false;

  Future<Uri?> resolve(
    String id,
    String? source, {
    bool download = false,
    Future<String?> Function()? missingUrl,
  }) async {
    if (_closed) return null;
    final name = sha256.convert(utf8.encode(id)).toString();
    final file = File.fromUri(_directory.uri.resolve('$name.art'));
    if (await file.exists()) return file.uri;
    if (!download || _closed) return null;
    return _loading.putIfAbsent(
      name,
      () => _fetch(file, source, missingUrl).whenComplete(() {
        _loading.remove(name);
      }),
    );
  }

  Future<Uri?> _fetch(
    File file,
    String? source,
    Future<String?> Function()? missingUrl,
  ) async {
    final stage = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      final url = officialImage(source ?? await missingUrl?.call());
      if (_closed || url == null) return null;
      for (final candidate in cloudImageCandidates(cloudThumbnail(url, 512))) {
        final request = http.Request('GET', Uri.parse(candidate))
          ..followRedirects = false;
        request.headers.addAll(cloudImageHeaders);
        const deadline = Duration(seconds: 8);
        final response = await (_client ??= http.Client())
            .send(request)
            .timeout(deadline);
        final body = StreamIterator(response.stream.timeout(deadline));
        final data = BytesBuilder(copy: false);
        try {
          if (response.statusCode == 403 || response.statusCode == 404) {
            await body.cancel();
            continue;
          }
          if (response.statusCode != 200 ||
              (response.contentLength ?? 0) > _limit) {
            return null;
          }
          while (await body.moveNext()) {
            if (_closed || data.length + body.current.length > _limit) {
              return null;
            }
            data.add(body.current);
          }
        } finally {
          await body.cancel();
        }
        final bytes = data.takeBytes();
        if (_closed || !_image(bytes)) return null;
        await _directory.create(recursive: true);
        await stage.writeAsBytes(bytes, flush: true);
        await stage.rename(file.path);
        if (_writes++ % 24 == 0) await _trim();
        return file.uri;
      }
      return null;
    } on Exception {
      return null;
    } finally {
      if (await stage.exists()) await stage.delete();
    }
  }

  static bool _image(Uint8List bytes) =>
      bytes.length >= 12 &&
      ((bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) ||
          (bytes[0] == 0x89 && String.fromCharCodes(bytes, 1, 4) == 'PNG') ||
          String.fromCharCodes(bytes, 0, 3) == 'GIF' ||
          (String.fromCharCodes(bytes, 0, 4) == 'RIFF' &&
              String.fromCharCodes(bytes, 8, 12) == 'WEBP'));

  Future<void> _trim() async {
    final files = await _directory
        .list()
        .where((file) => file is File && file.path.endsWith('.art'))
        .cast<File>()
        .toList();
    if (files.length <= _keep) return;
    final dated = await Future.wait(
      files.map((file) async => (file, await file.lastModified())),
    );
    dated.sort((left, right) => right.$2.compareTo(left.$2));
    for (final entry in dated.skip(_keep)) {
      await entry.$1.delete();
    }
  }

  void close() {
    _closed = true;
    _client?.close();
  }
}
