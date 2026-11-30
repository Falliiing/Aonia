import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../api/netease.dart';
import '../features/service.dart';
import 'controller.dart';
import 'track.dart';

Future<String?> downloadSong(
  StudioController studio,
  StudioTrack track, {
  Directory? directory,
}) async {
  final reply = FeatureReply(
    await studio.backend.runFeature(NeteaseEndpoint.songDownloadUrlV1, {
      'id': track.remoteId,
      'level': studio.quality,
    }),
  )..requireSuccess();
  final item = reply.data is List
      ? (reply.data as List).firstOrNull
      : reply.data;
  final url = item is Map && (item['code'] == null || item['code'] == 200)
      ? officialImage(item['url'])
      : null;
  if (url == null) throw const FeatureFailure('这首歌在当前账号下没有下载授权');
  final format =
      '${item['type'] ?? Uri.parse(url).pathSegments.last.split('.').last}'
          .toLowerCase();
  if (!{'mp3', 'flac', 'm4a', 'aac', 'wav', 'ogg', 'mp4'}.contains(format)) {
    throw const FeatureFailure('暂不支持此下载格式');
  }
  final base = '${track.title} - ${track.credit}'.replaceAll(
    RegExp(r'[<>:"/\\|?*\x00-\x1f]'),
    '_',
  );
  final name =
      '${String.fromCharCodes(base.runes.take(100))}${directory == null ? '' : ' (${track.remoteId})'}.$format';
  if (Platform.isAndroid) {
    await const MethodChannel('aonia/download')
        .invokeMethod<void>('save', {'url': url, 'name': name});
    return '已加入系统下载';
  }
  final path = directory == null
      ? (await getSaveLocation(suggestedName: name))?.path
      : File.fromUri(directory.uri.resolveUri(Uri(pathSegments: [name]))).path;
  if (path == null) return null;
  final target = File(path);
  if (directory != null && await target.exists()) {
    throw const FeatureFailure('目标文件已存在');
  }
  final stage = File('$path.${DateTime.now().microsecondsSinceEpoch}.part');
  final client = http.Client();
  try {
    final request = http.Request('GET', Uri.parse(url))
      ..followRedirects = false;
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) throw const FeatureFailure('下载地址已过期，请重试');
    final sink = stage.openWrite();
    try {
      await sink.addStream(
        response.stream.timeout(const Duration(seconds: 30)),
      );
    } finally {
      await sink.close();
    }
    if (await stage.length() == 0) throw const FeatureFailure('未收到音频文件');
    await stage.rename(target.path);
    return '歌曲已保存';
  } finally {
    client.close();
    if (await stage.exists()) await stage.delete();
  }
}
