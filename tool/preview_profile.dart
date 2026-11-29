import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:aonia/api/netease.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _cdn = 'https://p1.music.126.net/aonia-preview';
const _owner = {
  'userId': 10,
  'nickname': '海盐',
  'signature': '把沿途听见的声音，收进唱片。',
  'avatarUrl': '$_cdn/avatar.jpg',
  'backgroundUrl': '$_cdn/cover.jpg',
  'avatarDecoration': {'url': '$_cdn/frame.png'},
  'follows': 128,
  'followeds': 347,
};
const _peer = {'userId': 21, 'nickname': '晴川', 'avatarUrl': '$_cdn/cover.jpg'};

Future<Json> previewSocial(NeteaseEndpoint endpoint, Json args) async {
  final body = switch (endpoint) {
    NeteaseEndpoint.recommendResource => {
      'recommend': [
        for (final (index, title) in ['沿着海岸线', '公路的另一端', '云间电台'].indexed)
          {
            'id': index + 1,
            'name': title,
            'picUrl': '$_cdn/${['cover', 'dunes', 'avatar'][index]}.jpg',
          },
      ],
    },
    NeteaseEndpoint.recommendSongs => {
      'data': {
        'dailySongs': [
          {
            'id': 101,
            'name': '潮汐之间',
            'al': {'name': '地表来信', 'picUrl': '$_cdn/cover.jpg'},
            'ar': [
              {'name': '潮汐录音室'},
            ],
            'dt': 214000,
          },
        ],
      },
    },
    NeteaseEndpoint.loginStatus => {
      'data': {'code': 200, 'profile': _owner},
    },
    NeteaseEndpoint.userDetail => {'profile': _owner, 'level': 8},
    NeteaseEndpoint.vipInfoV2 => {
      'data': {'userId': 10, 'isSvip': true, 'redVipLevel': 5},
    },
    NeteaseEndpoint.listenDataTotal => {
      'data': {'totalListenHours': 426},
    },
    NeteaseEndpoint.userPlaylist => {
      'playlist': [
        {
          'id': 1,
          'name': '沿着海岸线',
          'coverImgUrl': '$_cdn/cover.jpg',
          'trackCount': 32,
        },
        {
          'id': 2,
          'name': '公路的另一端',
          'coverImgUrl': '$_cdn/dunes.jpg',
          'trackCount': 18,
        },
        {
          'id': 3,
          'name': '云间电台',
          'coverImgUrl': '$_cdn/avatar.jpg',
          'trackCount': 26,
        },
      ],
    },
    NeteaseEndpoint.userEvent => {
      'events': [
        {
          'id': 6,
          'user': _owner,
          'showTime': DateTime(2026, 11, 27).millisecondsSinceEpoch,
          'pics': [
            {'originUrl': '$_cdn/dunes.jpg'},
          ],
          'json': {
            'msg': '傍晚的沙丘很安静。把今天听的这首放在这里。',
            'song': {
              'id': 102,
              'name': '沙丘漫步',
              'album': {'picUrl': '$_cdn/dunes.jpg'},
            },
          },
        },
      ],
    },
    NeteaseEndpoint.event => {
      'event': [
        {
          'id': 9,
          'user': _peer,
          'info': {'likedCount': 18, 'commentCount': 2},
          'showTime': DateTime(2026, 11, 28).millisecondsSinceEpoch,
          'json': {
            'msg': '回程路上一直在听这张。',
            'song': {
              'id': 101,
              'name': '潮汐之间',
              'al': {'picUrl': '$_cdn/cover.jpg'},
              'ar': [
                {'name': '潮汐录音室'},
              ],
            },
          },
        },
      ],
    },
    NeteaseEndpoint.msgPrivate => {
      'msgs': [
        {
          'fromUser': _peer,
          'toUser': _owner,
          'lastMsg': '{"msg":"昨天的歌单收到了，谢谢。"}',
          'newMsgCount': 2,
        },
      ],
    },
    _ => <String, dynamic>{},
  };
  return {
    'status': 200,
    'body': {'code': 200, ...body},
  };
}

Future<void> installPreviewArt() async {
  final files = <String, Uint8List>{};
  for (final (name, asset) in const [
    ('cover', 'tidal'),
    ('dunes', 'dunes'),
    ('avatar', 'clouds'),
  ]) {
    files['$name.jpg'] = await File('assets/art/$asset.jpg').readAsBytes();
  }
  final recorder = ui.PictureRecorder(), canvas = ui.Canvas(recorder);
  const center = ui.Offset(96, 96);
  final gold = ui.Paint()
    ..color = const ui.Color(0xffedcc8c)
    ..strokeWidth = 3.5
    ..style = ui.PaintingStyle.stroke;
  canvas.drawArc(
    ui.Rect.fromCircle(center: center, radius: 78),
    -.85,
    5.9,
    false,
    gold,
  );
  canvas.drawArc(
    ui.Rect.fromCircle(center: center, radius: 84),
    .1,
    1.75,
    false,
    gold..strokeWidth = 1.4,
  );
  final star = ui.Path()
    ..moveTo(151, 21)
    ..quadraticBezierTo(153, 33, 163, 35)
    ..quadraticBezierTo(154, 37, 151, 48)
    ..quadraticBezierTo(149, 38, 139, 35)
    ..quadraticBezierTo(148, 32, 151, 21)
    ..close();
  canvas.drawPath(star, gold..style = ui.PaintingStyle.fill);
  final picture = recorder.endRecording(),
      image = await picture.toImage(192, 192);
  files['frame.png'] = Uint8List.sublistView(
    (await image.toByteData(format: ui.ImageByteFormat.png))!,
  );
  image.dispose();
  picture.dispose();
  debugNetworkImageHttpClientProvider = () => _ImageClient(files);
}

class _ImageClient extends Fake implements HttpClient {
  _ImageClient(this.files);
  final Map<String, Uint8List> files;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    if (url.host != 'p1.music.126.net' ||
        !url.path.startsWith('/aonia-preview/')) {
      throw StateError('Unexpected preview image: $url');
    }
    return _ImageRequest(files[url.pathSegments.last]!);
  }
}

class _ImageRequest extends Fake implements HttpClientRequest {
  _ImageRequest(this.bytes);
  final Uint8List bytes;
  @override
  final HttpHeaders headers = _ImageHeaders();
  @override
  Future<HttpClientResponse> close() async => _ImageResponse(bytes);
}

class _ImageHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _ImageResponse extends Stream<List<int>> implements HttpClientResponse {
  _ImageResponse(this.bytes);
  final Uint8List bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
