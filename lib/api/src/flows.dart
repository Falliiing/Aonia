import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as image;
import 'package:qr/qr.dart';

import '../netease_endpoint.dart';
import 'module_context.dart';
import 'playback_report.dart';
import 'protocol.dart';
import 'transport.dart';
import 'uploads.dart';
import 'wire.dart';

typedef Endpoint = NeteaseEndpoint;

Map<Endpoint, ModuleHandler> flowModules(DirectTransport transport) => {
  Endpoint.adListeningRightsGain: _claimAdReceipt,
  Endpoint.api: _customApi,
  Endpoint.audioMatch: _audioMatch,
  Endpoint.batch: (context, query) => context.request('/api/batch', {
    for (final entry in query.entries)
      if (entry.key.startsWith('/api/')) entry.key: entry.value,
  }, requestOptions(query)),
  Endpoint.checkMusic: _checkMusic,
  Endpoint.decrypt: (context, query) async =>
      _decrypt(transport.protocol, query),
  Endpoint.eapiDecrypt: (context, query) async =>
      _decrypt(transport.protocol, {...query, 'crypto': 'eapi'}),
  Endpoint.innerVersion: (context, query) async => answer({
    'code': 200,
    'data': {'version': upstreamVersion},
  }),
  Endpoint.loginQrCheck: _qrCheck,
  Endpoint.loginQrCreate: _qrCreate,
  Endpoint.playlistTrackAll: _playlistPage,
  Endpoint.playlistTracks: _playlistTracks,
  Endpoint.registerAnonimous: (context, query) =>
      _anonymous(context, query, transport.device),
  Endpoint.registerChecktokenV2: (context, query) =>
      _verification(context, 'v2'),
  Endpoint.registerChecktokenV3: (context, query) =>
      _verification(context, 'v3'),
  Endpoint.registerNeapikey: (context, query) async =>
      answer(await transport.refreshNeapi(query)),
  Endpoint.registerXeapikey: (context, query) async => answer(
    await transport.exchange({
      for (final key in ['deviceId', 'currentKeyVersion'])
        if (query.containsKey(key)) key: query[key],
    }),
  ),
  Endpoint.relatedPlaylist: _related,
  Endpoint.scrobble: _scrobble,
  Endpoint.scrobbleV1: reportPlayback,
  Endpoint.songUrl: _songUrl,
  Endpoint.songUrlMatch: _matchAuthorizedUrl,
  Endpoint.songUrlV1: _songUrlV1,
  Endpoint.songUrlV1302: _songRedirect,
  Endpoint.userEventAll: _events,
  Endpoint.verifyGetQr: _verifyQr,
  ...uploadModules,
};

Future<Json> _claimAdReceipt(ModuleContext context, Json query) async {
  if (!truth(query['reqUid']) ||
      !truth(query['contextInfo']) ||
      !truth(query['exposureTime'])) {
    return failure(400, '需要实际广告回调提供的凭据');
  }
  final receipt = <String, dynamic>{
    'reqUid': query['reqUid'],
    'exposureTime': wireInteger(query['exposureTime']),
    'playContinuously': optionBool(query['playContinuously']) == true,
    'creativeType': wireInteger(query['creativeType'] ?? 36),
    'rightsGainMethod': wireInteger(query['rightsGainMethod'] ?? 2),
    if (query.containsKey('uid')) 'userId': wireInteger(query['uid']),
    for (final key in [
      'clickTime',
      'extraRightsType',
      'source',
      'extraRightsGainMethod',
      'extraRightsGainDuration',
      'nextRightsGainDuration',
      'rightsGainType',
      'rightsGainDuration',
      'gainMethodStep',
      'installed',
      'sniffTime',
    ])
      if (query.containsKey(key)) key: wireInteger(query[key]),
    for (final key in ['generalRightsInfo', 'rightsExtJson', 'contextInfo'])
      if (query.containsKey(key))
        key: query[key] is String ? query[key] : wireJson(query[key]),
    if (query.containsKey('appInfo'))
      'appInfo': query['appInfo'] is String
          ? jsonDecode(query['appInfo'])
          : query['appInfo'],
  };
  final response = await context.request('/api/ad/listening/rights/gain', {
    'reqParam': wireJson(receipt),
  }, requestOptions(query, 'xeapi', 'v3'));
  if (response['status'] != 200 || field(response['body'], 'code') != 200) {
    return response;
  }
  return answer({'code': 200, 'data': response['body']});
}

Future<Json> _matchAuthorizedUrl(ModuleContext context, Json query) async {
  if (query['source'] != null && query['source'] != 'netease') {
    return failure(422, '本机模式不依赖第三方音源');
  }
  final response = await _songUrl(context, query);
  final url = field(field(field(response['body'], 'data'), 0), 'url');
  return truth(url)
      ? answer({'code': 200, 'data': url, 'proxyUrl': ''})
      : failure(404, '没有可用的授权播放地址');
}

Future<Json> _customApi(ModuleContext context, Json query) {
  final route = query['uri'];
  if (route is! String ||
      !RegExp(r'^/api/[\w/-]+$').hasMatch(route) ||
      route.contains('//')) {
    return Future.value(failure(400, '需要网易云接口路径'));
  }
  dynamic payload = query['data'];
  if (payload is String) {
    try {
      payload = jsonDecode(payload);
    } on FormatException {
      payload = {};
    }
  }
  final data = asFields(payload);
  if (data['cookie'] is String) {
    query['cookie'] = data['cookie'] = parseCookies(data['cookie']);
  }
  return context.request(route, data, requestOptions(query));
}

Future<Json> _audioMatch(ModuleContext context, Json query) async {
  final response = await context.resource(
    'GET',
    Uri.https('interface.music.163.com', '/api/music/audio/match', {
      'sessionId': '0123456789abcdef',
      'algorithmCode': 'shazam_v2',
      'duration': '${query['duration']}',
      'rawdata': '${query['audioFP']}',
      'times': '1',
      'decrypt': '1',
    }),
  );
  return answer({
    'code': 200,
    'data': jsonDecode(utf8.decode(response.bytes))['data'],
  });
}

Future<Json> _checkMusic(ModuleContext context, Json query) async {
  final response = await context.request('/api/song/enhance/player/url', {
    'ids': '[${wireInteger(query['id'])}]',
    'br': wireInteger(query['br'] ?? 999000),
  }, requestOptions(query, 'weapi'));
  final body = asFields(response['body']);
  final playable =
      body['code'] == 200 && field(field(body['data'], 0), 'code') == 200;
  return {
    ...response,
    'body': {
      'code': 200,
      'success': playable,
      'message': playable ? 'ok' : '亲爱的,暂无版权',
    },
  };
}

Json _decrypt(MusicProtocol protocol, Json query) {
  final raw = query['data'] ?? query['hexString'];
  if (!truth(raw)) return failure(400, 'data is required');
  final request = optionBool(query['isReq'] ?? true) == true;
  final mode = query['crypto'] ?? 'eapi';
  try {
    dynamic result;
    switch (mode) {
      case 'api':
        result = raw is String ? jsonDecode(raw) : raw;
      case 'linuxapi':
        result = request
            ? protocol.linuxRequest(
                (raw as String).replaceAll(RegExp(r'\s'), ''),
              )
            : raw is String
            ? jsonDecode(raw)
            : raw;
      case 'eapi':
      case 'weapi':
        if (request && mode == 'weapi') return failure(400, '不支持解密 weapi 请求');
        final hex = (raw as String).replaceAll(RegExp(r'\s'), '');
        result = request
            ? protocol.eapiRequest(hex)
            : protocol.decodeResponse(hexBytes(hex));
      case 'xeapi':
        if (request) return failure(400, '不支持解密 xeapi 请求');
        result = protocol.decodeResponse(base64Decode(raw as String));
      default:
        return failure(400, '未知加密方式');
    }
    return answer({'code': 200, 'data': result});
  } catch (_) {
    return failure(400, '无效的加密数据');
  }
}

String _qrImage(String url) {
  final matrix = QrImage(
    QrCode(
      payload: QrPayload.fromString(url),
      errorCorrectLevel: QrErrorCorrectLevel.medium,
    ),
  );
  const quiet = 4, scale = 4;
  final side = (matrix.moduleCount + 2 * quiet) * scale;
  final bitmap = image.Image(width: side, height: side, numChannels: 3);
  image.fill(bitmap, color: image.ColorRgb8(255, 255, 255));
  for (var row = 0; row < matrix.moduleCount; row++) {
    for (var column = 0; column < matrix.moduleCount; column++) {
      if (!matrix.isDark(row, column)) continue;
      final left = (column + quiet) * scale, top = (row + quiet) * scale;
      image.fillRect(
        bitmap,
        x1: left,
        y1: top,
        x2: left + scale - 1,
        y2: top + scale - 1,
        color: image.ColorRgb8(0, 0, 0),
      );
    }
  }
  return 'data:image/png;base64,${base64Encode(image.encodePng(bitmap))}';
}

Future<Json> _qrCreate(ModuleContext context, Json query) async {
  if (!truth(query['key'])) return failure(400, '缺少二维码 key');
  final params = {'codekey': '${query['key']}'};
  if (query['platform'] == 'web') {
    final cookie = parseCookies(query['cookie']);
    final device =
        cookie['sDeviceId'] ?? 'unknown-${context.random.nextInt(1000000)}';
    params['chainId'] = 'v1_${device}_web_login_${context.millis()}';
  }
  final url = Uri.https('music.163.com', '/login', params).toString();
  return answer({
    'code': 200,
    'data': {
      'qrurl': url,
      'qrimg': optionBool(query['qrimg']) == true ? _qrImage(url) : '',
    },
  });
}

Future<Json> _qrCheck(ModuleContext context, Json query) async {
  final response = await context.request('/api/login/qrcode/client/login', {
    'key': query['key'],
    'type': 3,
  }, requestOptions(query));
  final cookies = (response['cookie'] as List?) ?? [];
  return answer({
    ...asFields(response['body']),
    'cookie': cookies.join(';'),
  }, cookies: cookies);
}

Future<Json> _verifyQr(ModuleContext context, Json query) async {
  final params = wireJson({
    'event_id': field(query, 'evid'),
    'sign': field(query, 'sign'),
  });
  final response = await context.request('/api/frontrisk/verify/getqrcode', {
    'verifyConfigId': field(query, 'vid'),
    'verifyType': field(query, 'type'),
    'token': field(query, 'token'),
    'params': params,
    'size': 150,
  }, requestOptions(query, 'weapi'));
  final code = field(field(response['body'], 'data'), 'qrCode');
  if (!truth(code)) return response;
  final url = Uri.https('st.music.163.com', '/encrypt-pages', {
    'qrCode': '$code',
    'verifyToken': '${query['token']}',
    'verifyId': '${query['vid']}',
    'verifyType': '${query['type']}',
    'params': params,
  }).toString();
  return answer({
    'code': 200,
    'data': {'qrCode': code, 'qrurl': url, 'qrimg': _qrImage(url)},
  });
}

Future<Json> _verification(ModuleContext context, String version) async {
  final token = await context.verification?.call(version);
  if (token == null || token.isEmpty) {
    return answer({
      'code': 403,
      'message': '尚未提供官方验证凭证',
      'registered': false,
      'token': '',
    }, status: 403);
  }
  return answer({'code': 200, 'token': token, 'registered': true});
}

Future<Json> _anonymous(
  ModuleContext context,
  Json query,
  String device,
) async {
  const mask = '3go8&\$8*3*3h0k(2)2';
  final encoded = [
    for (var index = 0; index < device.length; index++)
      device.codeUnitAt(index) ^ mask.codeUnitAt(index % mask.length),
  ];
  final name = base64Encode(
    utf8.encode('$device ${base64Encode(md5.convert(encoded).bytes)}'),
  );
  final result = await context.request('/api/register/anonimous', {
    'username': name,
  }, requestOptions(query, 'xeapi'));
  return result['body']['code'] == 200
      ? {
          ...result,
          'body': {
            ...asFields(result['body']),
            'cookie': (result['cookie'] as List? ?? []).join(';'),
          },
        }
      : result;
}

Future<Json> _playlistPage(ModuleContext context, Json query) async {
  final result = await context.request('/api/v6/playlist/detail', {
    'id': field(query, 'id'),
    'n': 100000,
    's': whenFalsy(query['s'], () => 8),
  }, requestOptions(query));
  final playlist = field(result['body'], 'playlist');
  final trackIds = field(playlist, 'trackIds');
  final tracks = trackIds is List && trackIds.isNotEmpty
      ? trackIds
      : field(playlist, 'tracks') ?? trackIds;
  if (tracks is! List) {
    return result['body']['code'] != 200 ? result : failure(502, '歌单缺少曲目列表');
  }
  final offset = whenFalsy(wireInteger(query['offset']), () => 0) as int,
      limit = whenFalsy(wireInteger(query['limit']), () => 1000) as int;
  int bound(int index) =>
      (index < 0 ? tracks.length + index : index).clamp(0, tracks.length);
  final start = bound(offset), end = bound(offset + limit);
  final ids = tracks
      .sublist(start, math.max(start, end))
      .map((entry) => {'id': entry is Map ? entry['id'] : entry})
      .toList();
  if (ids.isEmpty) {
    return answer({'code': 200, 'songs': [], 'more': false, 'nextOffset': end});
  }
  final details = await context.request('/api/v3/song/detail', {
    'c': wireJson(ids),
  }, requestOptions(query));
  final body = details['body'];
  if (body is Map && body['code'] == 200) {
    final rows = body['songs'];
    final lookup = {
      if (rows is List)
        for (final song in rows.whereType<Map>()) '${song['id']}': song,
    };
    return {
      ...details,
      'body': {
        ...body,
        'songs': [for (final entry in ids) ?lookup['${entry['id']}']],
        'more': end < tracks.length,
        'nextOffset': end,
      },
    };
  }
  return details;
}

Future<Json> _playlistTracks(ModuleContext context, Json query) async {
  final tracks = wireSplit(query['tracks'], ',');
  final data = {
    'op': field(query, 'op'),
    'pid': field(query, 'pid'),
    'trackIds': wireJson(tracks),
    'imme': 'true',
  };
  try {
    final result = await context.request(
      '/api/playlist/manipulate/tracks',
      data,
      requestOptions(query),
    );
    return answer(result);
  } on MusicFailure catch (error) {
    if (field(error.body, 'code') != 512) {
      return answer(error.body ?? error.result['body']);
    }
    return context.request('/api/playlist/manipulate/tracks', {
      ...data,
      'trackIds': wireJson([...tracks, ...tracks]),
    }, requestOptions(query));
  }
}

Future<Json> _songUrl(ModuleContext context, Json query) async {
  final ids = '${query['id']}'.split(',');
  final result = await context.request('/api/song/enhance/player/url', {
    'ids': wireJson(ids),
    'br': wireInteger(query['br'] ?? 999000),
  }, requestOptions(query));
  final data = result['body']['data'];
  if (data is! List) return result;
  final songs = [...data]
    ..sort(
      (left, right) =>
          ids.indexOf('${left['id']}').compareTo(ids.indexOf('${right['id']}')),
    );
  return answer({'code': 200, 'data': songs});
}

Json _qualityOptions(Json query, [String mode = '']) {
  final options = requestOptions(query, mode);
  if (query['level'] == 'vivid') {
    options['cookie'] = {
      ...parseCookies(options['cookie']),
      'os': 'android',
      'appver': '9.5.61',
    };
  }
  return options;
}

Json _qualityData(Json query) => {
  'ids': '[${query['id']}]',
  'level': field(query, 'level'),
  'encodeType': query['level'] == 'vivid' ? 'mp3' : 'flac',
  if (query['level'] == 'sky') 'immerseType': query['immerseType'] ?? 'c51',
};
Future<Json> _songUrlV1(ModuleContext context, Json query) async {
  if (optionBool(query['unblock']) == true) {
    return failure(422, '本地客户端仅使用网易云授权播放地址');
  }
  return context.request(
    '/api/song/enhance/player/url/v1',
    _qualityData(query),
    _qualityOptions(query, 'xeapi'),
  );
}

Future<Json> _songRedirect(ModuleContext context, Json query) async {
  final options = _qualityOptions(query);
  var result = await context.request('/api/song/enhance/download/url/v1', {
    'id': field(query, 'id'),
    'immerseType': 'c51',
    'level': field(query, 'level'),
  }, options);
  dynamic urlOf(Json reply) {
    final data = field(reply['body'], 'data');
    return data is List ? field(field(data, 0), 'url') : field(data, 'url');
  }

  if (!truth(urlOf(result))) {
    result = await context.request(
      '/api/song/enhance/player/url/v1',
      _qualityData(query),
      options,
    );
  }
  final url = urlOf(result);
  if (!truth(url)) return result;
  return {
    ...answer('', status: 302, cookies: (result['cookie'] as List?) ?? []),
    'redirectUrl': url,
  };
}

Future<Json> _events(ModuleContext context, Json query) async {
  final account = await context.invoke(Endpoint.userAccount, query);
  final body = asFields(account['body']);
  final uid = whenFalsy(
    field(body['account'], 'id'),
    () => field(body['profile'], 'userId'),
  );
  final cookies = <dynamic>[...?account['cookie'] as List?];
  if (!truth(uid)) {
    return account['status'] != 200 ||
            body['code'] != null && body['code'] != 200
        ? account
        : answer(
            {'code': 401, 'message': 'A valid login cookie is required'},
            status: 401,
            cookies: cookies,
          );
  }
  final seen = <String>{}, cursors = <String>{}, events = <dynamic>[];
  dynamic cursor = -1;
  num? size;
  for (var page = 1; page <= 1000; page++) {
    final reply = await context.invoke(Endpoint.userEvent, {
      ...query,
      'uid': uid,
      'lasttime': cursor,
      'limit': 100,
    });
    final data = asFields(reply['body']);
    cookies.addAll((reply['cookie'] as List?) ?? []);
    if (reply['status'] != 200 || data['code'] != 200) {
      return {...reply, 'cookie': cookies};
    }
    if (page == 1 && data['size'] != null) {
      final number = wireNumber(data['size']);
      if (number.isFinite) size = number;
    }
    for (final event in (data['events'] as List?) ?? []) {
      final id = field(event, 'id');
      if (absent(id) || seen.add('$id')) events.add(event);
    }
    cursor = data['lasttime'];
    if (!truth(data['more'])) {
      return answer({
        'code': 200,
        'events': events,
        'size': size,
        'retrievedCount': events.length,
        'unavailableCount': size == null
            ? null
            : math.max(0, size - events.length),
        'sizeMismatch': size == null ? null : size != events.length,
        'pageCount': page,
        'more': false,
        'lasttime': cursor,
      }, cookies: cookies);
    }
    if (cursor == null || '$cursor'.isEmpty || !cursors.add('$cursor')) {
      return {
        ...failure(502, 'Upstream event pagination cursor stalled'),
        'cookie': cookies,
      };
    }
  }
  return {
    ...failure(502, 'Upstream event pagination exceeded 1000 pages'),
    'cookie': cookies,
  };
}

Future<Json> _related(ModuleContext context, Json query) async {
  final reply = await context.resource(
    'GET',
    Uri.https('music.163.com', '/playlist', {'id': '${query['id']}'}),
  );
  final pattern = RegExp(
    r'<div class="cver u-cover u-cover-3">[\s\S]*?<img src="([^"]+)">[\s\S]*?<a class="sname f-fs1 s-fc0" href="/playlist\?id=([^"]+)"[^>]*>([^<]+?)</a>[\s\S]*?<a class="nm nm f-thide s-fc3" href="/user/home\?id=([^"]+)"[^>]*>([^<]+?)</a>',
  );
  return answer({
    'code': 200,
    'playlists': [
      for (final match in pattern.allMatches(utf8.decode(reply.bytes)))
        {
          'creator': {'userId': match[4], 'nickname': match[5]},
          'coverImgUrl': match[1]!.replaceFirst(RegExp(r'\?param=50y50$'), ''),
          'name': match[3],
          'id': match[2],
        },
    ],
  });
}

Future<Json> _scrobble(ModuleContext context, Json query) async {
  final options = {
    ...requestOptions(query, 'eapi'),
    'host': 'clientlog.music.163.com',
    'cookie': {'os': 'osx', ...parseCookies(query['cookie'])},
  };
  final common = {
    'id': field(query, 'id'),
    'type': 'song',
    'mainsite': '1',
    'mainsiteWeb': '1',
    'content': 'id=${query['sourceid']}',
  };
  final start = await context.request('/api/feedback/weblog', {
    'logs': wireJson([
      {'action': 'startplay', 'json': common},
    ]),
  }, options);
  final play = await context.request('/api/feedback/weblog', {
    'logs': wireJson([
      {
        'action': 'play',
        'json': {
          ...common,
          'download': 0,
          'end': 'playend',
          'sourceId': field(query, 'sourceid'),
          'time': field(query, 'time'),
          'wifi': 0,
          'source': 'list',
        },
      },
    ]),
  }, options);
  return answer({
    'code': 200,
    'data': 'success',
    'details': {'startplay': start['body'], 'play': play['body']},
  });
}
