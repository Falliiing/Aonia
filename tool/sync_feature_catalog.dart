import 'dart:convert';
import 'dart:io';

import 'package:aonia/api/netease_endpoint.dart';
import 'package:aonia/api/src/wire.dart' show upstreamCommit;
import 'package:archive/archive.dart';

void main(List<String> args) {
  if (args.isEmpty) throw ArgumentError('需要上游 Git 仓库路径，可追加 --check');
  final packed = Process.runSync(
    'git',
    [
      '-C',
      args.first,
      'archive',
      '--format=tar',
      upstreamCommit,
      'module',
      'server.js',
      'public/docs/home.md',
    ],
    stdoutEncoding: null,
    stderrEncoding: utf8,
  );
  if (packed.exitCode != 0) throw StateError('${packed.stderr}');
  final archive = TarDecoder().decodeBytes(packed.stdout as List<int>);
  String source(String path) =>
      utf8.decode(archive.findFile(path)!.readBytes()!);
  final server = source('server.js');
  final special = {
    for (final match in RegExp(
      r"'([\w-]+)\.js'\s*:\s*'(/[^']+)'",
    ).allMatches(server))
      match[1]!: match[2]!,
  };
  final docs = <String, String>{};
  var heading = '';
  for (final line in const LineSplitter().convert(
    source('public/docs/home.md'),
  )) {
    final section = RegExp(r'^#{2,6}\s+(.*)').firstMatch(line);
    if (section != null) {
      heading = section[1]!.replaceFirst(RegExp(r'^\d+[.)、]\s*'), '').trim();
    }
    final route = RegExp(r'接口地址\s*[:：]?\s*\**\s*`?(/[A-Za-z0-9_/-]+)')
        .firstMatch(line);
    if (route != null && heading.isNotEmpty) {
      docs.putIfAbsent(route[1]!, () => heading);
    }
  }
  const names = {
    'api': '官方接口查询',
    'batch': '批量查询',
    'login_qr_key': '获取登录码',
    'login_qr_check': '检查扫码状态',
    'login_qr_create': '生成登录二维码',
    'song_url_match': '匹配授权播放地址',
    'login': '邮箱登录',
    'login_cellphone': '手机号登录',
    'song_url_ncmget': '旧版音源兼容接口',
    'ad_listening_rights_gain': '提交广告权益回执',
    'register_checktoken_v2': '检查官方验证凭证 V2',
    'register_checktoken_v3': '检查官方验证凭证 V3',
    'register_neapikey': '更新协议配置',
    'register_xeapikey': '协商会话密钥',
    'inner_version': '客户端接口版本',
    'banner': '横幅推荐',
    'comment_add': '发表评论',
    'comment_delete': '删除评论',
    'comment_reply': '回复评论',
    'decrypt': '解码协议数据',
    'eapi_decrypt': '解码 EAPI 数据',
    'listentogether_accept': '接受一起听邀请',
    'user_bindingcellphone': '绑定手机号',
    'yunbei_expense': '云贝支出',
    'yunbei_receipt': '云贝收入',
  };
  const extras = {
    'decrypt': ['crypto'],
    'cloud': ['songFile', 'song', 'album', 'artist'],
    'voice_upload': ['songFile', 'imgFile'],
    'avatar_upload': ['imgFile'],
    'playlist_cover_update': ['imgFile'],
    'ad_listening_rights_gain': [
      'reqUid',
      'contextInfo',
      'exposureTime',
      'clickTime',
      'extraRightsType',
      'playContinuously',
      'source',
      'creativeType',
      'rightsGainMethod',
      'extraRightsGainMethod',
      'extraRightsGainDuration',
      'nextRightsGainDuration',
      'rightsGainType',
      'rightsGainDuration',
      'gainMethodStep',
      'generalRightsInfo',
      'rightsExtJson',
      'appInfo',
      'installed',
      'sniffTime',
      'uid',
    ],
  };
  const omit = {
    'cookie',
    'proxy',
    'realIP',
    'randomCNIP',
    'domain',
    'headers',
    'e_r',
    'crypto',
    'checkToken',
    'unblock',
    'proxyUrl',
  };
  final modules =
      archive.files
          .where((file) => RegExp(r'^module/[^/]+\.js$').hasMatch(file.name))
          .toList()
        ..sort((left, right) => left.name.compareTo(right.name));
  final output = StringBuffer(
    "part of 'catalog.dart';\n\nconst _upstream = <String, (String, String, String)>{\n",
  );
  String literal(String value) => jsonEncode(value).replaceAll(r'$', r'\$');
  final visited = <NeteaseEndpoint>{};
  for (final file in modules) {
    final module = file.name.substring(7, file.name.length - 3);
    final route = special[module] ?? '/${module.replaceAll('_', '/')}';
    final item = NeteaseEndpoint.resolve(module);
    if (item == null || route != item.path) {
      throw StateError('路由不一致: $module $route');
    }
    visited.add(item);
    final js = source(file.name);
    final comment = RegExp(r'^\s*//\s*([^\r\n]{2,65})').firstMatch(js)?[1];
    final label = names[module] ?? docs[route] ?? comment ?? module;
    final fields = <String>{
      ...?extras[module],
      for (final match in RegExp(
        r'''\bquery(?:\??\.([\w]+)|\[['"]([\w-]+)['"]\])''',
      ).allMatches(js))
        (match[1] ?? match[2])!,
      for (final match in RegExp(
        r'\b(?:const|let)\s*\{([^{}]+)\}\s*=\s*query\b',
      ).allMatches(js))
        for (final part in match[1]!.split(','))
          if (RegExp(r'^\s*\w+').hasMatch(part))
            RegExp(r'^\s*(\w+)').firstMatch(part)![1]!,
    }..removeAll(omit);
    if (module == 'decrypt') fields.add('crypto');
    output.writeln(
      '  ${literal(module)}: (${literal(route)}, ${literal(label)}, ${literal(fields.join(' '))}),',
    );
  }
  if (visited.length != NeteaseEndpoint.values.length) {
    throw StateError('Dart 接口与上游模块数量不同');
  }
  output.writeln('};');
  final sdk = StringBuffer(
    "part of 'netease.dart';\n\nclass NeteaseOperations {\n  const NeteaseOperations._(this._music);\n  final NeteaseMusic _music;\n",
  );
  for (final item in visited) {
    sdk.writeln(
      '  Future<Json> ${item.name}([Json parameters = const {}]) => _music.call(NeteaseEndpoint.${item.name}, parameters);',
    );
  }
  sdk.writeln(
    '  Future<Json> Function([Json]) operator [](NeteaseEndpoint endpoint) => switch(endpoint) {',
  );
  for (final item in visited) {
    sdk.writeln('    NeteaseEndpoint.${item.name} => ${item.name},');
  }
  sdk.writeln('  };\n}');
  final targetFiles = {
    'lib/features/catalog_data.g.dart': output,
    'lib/api/operations.g.dart': sdk,
  };
  final temporary = Directory.systemTemp.createTempSync('aonia-catalog-');
  try {
    for (final entry in targetFiles.entries) {
      final generated = File(entry.key);
      final candidate = File.fromUri(temporary.uri.resolve('catalog.dart'))
        ..writeAsStringSync(entry.value.toString());
      final result = Process.runSync(Platform.resolvedExecutable, [
        'format',
        '--language-version=3.14',
        candidate.path,
      ]);
      if (result.exitCode != 0) throw StateError('${result.stderr}');
      final text = candidate.readAsStringSync().replaceAll('\r\n', '\n');
      if (args.contains('--check')) {
        if (!generated.existsSync() ||
            generated.readAsStringSync().replaceAll('\r\n', '\n') != text) {
          throw StateError('${generated.path} 已过期');
        }
      } else {
        generated.parent.createSync(recursive: true);
        generated.writeAsStringSync(text);
      }
    }
  } finally {
    temporary.deleteSync(recursive: true);
  }
  stdout.writeln(
    '${visited.length} upstream routes verified at $upstreamCommit',
  );
}
