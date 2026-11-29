import 'dart:convert';

import '../api/netease.dart';

part 'catalog_data.g.dart';

enum FeatureGroup {
  discover('发现与推荐'),
  songs('歌曲与歌词'),
  records('专辑与歌手'),
  lists('歌单'),
  media('视频与播客'),
  cloud('音乐云盘'),
  social('社区与消息'),
  account('账号与个人'),
  rewards('会员与创作'),
  tools('工具');

  const FeatureGroup(this.label);
  final String label;
}

class MusicFeature {
  const MusicFeature(this.endpoint, this.title, this.fields, this.group);
  final NeteaseEndpoint endpoint;
  final String title;
  final List<String> fields;
  final FeatureGroup group;

  static final all = List<MusicFeature>.unmodifiable([
    for (final entry in _upstream.entries)
      MusicFeature(
        NeteaseEndpoint.resolve(entry.value.$1)!,
        entry.value.$2,
        List.unmodifiable(
          entry.value.$3.split(' ').where((key) => key.isNotEmpty),
        ),
        _group(entry.key),
      ),
  ]);
  static final byEndpoint = Map<NeteaseEndpoint, MusicFeature>.unmodifiable({
    for (final item in all) item.endpoint: item,
  });

  static List<MusicFeature> search(String query, [FeatureGroup? group]) {
    final keywords = query.trim().toLowerCase().split(RegExp(r'\s+'));
    return all.where((item) {
      final text =
          '${item.title} ${item.endpoint.module} ${item.endpoint.path} ${item.group.label}'
              .toLowerCase();
      return (group == null || item.group == group) &&
          keywords.every(text.contains);
    }).toList();
  }

  static FeatureGroup _group(String module) {
    final prefix = module.split('_').first.toLowerCase();
    if (module.startsWith('user_cloud') ||
        prefix == 'cloud' ||
        module.startsWith('song_cloud')) {
      return FeatureGroup.cloud;
    }
    if (module.startsWith('user_playlist') ||
        module.startsWith('top_playlist') ||
        module == 'related_playlist' ||
        module == 'simi_playlist') {
      return FeatureGroup.lists;
    }
    if (module.startsWith('top_album') || module.startsWith('top_artists')) {
      return FeatureGroup.records;
    }
    return switch (prefix) {
      'playlist' || 'pl' => FeatureGroup.lists,
      'song' ||
      'lyric' ||
      'like' ||
      'likelist' ||
      'dislike' ||
      'scrobble' ||
      'music' ||
      'audio' ||
      'sheet' ||
      'check' => FeatureGroup.songs,
      'album' ||
      'digitalalbum' ||
      'artist' ||
      'artists' => FeatureGroup.records,
      'mv' ||
      'video' ||
      'mlog' ||
      'dj' ||
      'djradio' ||
      'voicelist' ||
      'voice' ||
      'program' ||
      'broadcast' ||
      'radio' => FeatureGroup.media,
      'msg' ||
      'send' ||
      'comment' ||
      'event' ||
      'hug' ||
      'follow' ||
      'listentogether' ||
      'topic' ||
      'share' ||
      'fans' ||
      'resource' => FeatureGroup.social,
      'login' ||
      'logout' ||
      'user' ||
      'avatar' ||
      'captcha' ||
      'activate' ||
      'nickname' ||
      'verify' ||
      'device' ||
      'deviceinfo' ||
      'countries' ||
      'cellphone' ||
      'rebind' ||
      'register' ||
      'setting' ||
      'get' ||
      'listen' => FeatureGroup.account,
      'vip' ||
      'yunbei' ||
      'musician' ||
      'rep' ||
      'ugc' ||
      'creator' ||
      'fanscenter' ||
      'thinktank' ||
      'sign' ||
      'signin' ||
      'ad' ||
      'middle' ||
      'daily' => FeatureGroup.rewards,
      'api' ||
      'decrypt' ||
      'eapi' ||
      'batch' ||
      'weblog' ||
      'inner' ||
      'lbs' => FeatureGroup.tools,
      _ => FeatureGroup.discover,
    };
  }

  bool get local => const {
    NeteaseEndpoint.innerVersion,
    NeteaseEndpoint.loginQrCreate,
    NeteaseEndpoint.decrypt,
    NeteaseEndpoint.eapiDecrypt,
  }.contains(endpoint);

  bool get needsConfirmation =>
      !local &&
      !const {
        NeteaseEndpoint.toplist,
        NeteaseEndpoint.toplistDetail,
        NeteaseEndpoint.userPlaylist,
        NeteaseEndpoint.playlistDetail,
        NeteaseEndpoint.playlistTrackAll,
        NeteaseEndpoint.userCloud,
        NeteaseEndpoint.userCloudDetail,
        NeteaseEndpoint.songDetail,
        NeteaseEndpoint.search,
        NeteaseEndpoint.cloudsearch,
        NeteaseEndpoint.commentMusic,
        NeteaseEndpoint.recommendSongs,
        NeteaseEndpoint.album,
        NeteaseEndpoint.artistDetail,
        NeteaseEndpoint.lyric,
        NeteaseEndpoint.loginStatus,
        NeteaseEndpoint.userAccount,
        NeteaseEndpoint.personalized,
      }.contains(endpoint);

  static const _required = {
    NeteaseEndpoint.playlistCreate: ['name'],
    NeteaseEndpoint.playlistTracks: ['op', 'pid', 'tracks'],
    NeteaseEndpoint.playlistDelete: ['id'],
    NeteaseEndpoint.playlistTrackAll: ['id'],
    NeteaseEndpoint.playlistDetail: ['id'],
    NeteaseEndpoint.songDetail: ['ids'],
    NeteaseEndpoint.userCloudDel: ['id'],
    NeteaseEndpoint.userPlaylist: ['uid'],
    NeteaseEndpoint.cloud: ['songFile'],
    NeteaseEndpoint.avatarUpload: ['imgFile'],
    NeteaseEndpoint.playlistCoverUpdate: ['id', 'imgFile'],
    NeteaseEndpoint.voiceUpload: ['songFile', 'voiceListId'],
    NeteaseEndpoint.loginQrCreate: ['key'],
    NeteaseEndpoint.loginQrCheck: ['key'],
    NeteaseEndpoint.commentMusic: ['id'],
    NeteaseEndpoint.loginCellphone: ['phone'],
    NeteaseEndpoint.captchaSent: ['phone'],
    NeteaseEndpoint.captchaVerify: ['phone', 'captcha'],
    NeteaseEndpoint.cloudsearch: ['keywords'],
    NeteaseEndpoint.adListeningRightsGain: [
      'reqUid',
      'contextInfo',
      'exposureTime',
    ],
  };
  bool requiredField(String name) =>
      _required[endpoint]?.contains(name) == true;
  static bool isFile(String name) => name == 'songFile' || name == 'imgFile';
  static bool secret(String name) => RegExp(
    'cookie|password|token|captcha|secret|(?:session|private|csrf|auth)key|^authorization\$|^music_[ua]\$',
    caseSensitive: false,
  ).hasMatch(name);

  Json parameters(
    Map<String, String> inputs, {
    String extra = '',
    Map<String, MusicUpload> files = const {},
  }) {
    final args = <String, dynamic>{};
    if (extra.trim().isNotEmpty) {
      final decoded = jsonDecode(extra);
      if (decoded is! Json) throw const FormatException('补充参数需要是 JSON 对象');
      args.addAll(decoded);
    }
    for (final entry in inputs.entries) {
      if (entry.value.trim().isEmpty) continue;
      if (const {
            'data',
            'appInfo',
            'contextInfo',
            'generalRightsInfo',
            'rightsExtJson',
          }.contains(entry.key) &&
          RegExp(r'^\s*[\[{]').hasMatch(entry.value)) {
        args[entry.key] = jsonDecode(entry.value);
      } else {
        args[entry.key] = entry.value;
      }
    }
    args.addAll(files);
    for (final field in _required[endpoint] ?? const <String>[]) {
      if (args[field] == null ||
          args[field].toString().trim().isEmpty ||
          isFile(field) && args[field] is! MusicUpload) {
        throw FormatException('请填写${fieldLabel(field)}');
      }
    }
    return args;
  }
}

String fieldLabel(String name) =>
    const {
      'id': '资源 ID',
      'ids': '资源 ID（逗号分隔）',
      'uid': '用户 ID',
      'pid': '歌单 ID',
      'name': '名称',
      'type': '类型',
      't': '操作类型',
      'keywords': '关键词',
      'keyword': '关键词',
      'limit': '每页数量',
      'offset': '偏移量',
      'before': '上一页时间',
      'pageNo': '页码',
      'pageSize': '每页数量',
      'tracks': '歌曲 ID（逗号分隔）',
      'op': '操作',
      'privacy': '可见性',
      'songFile': '音频文件',
      'imgFile': '图片文件',
      'content': '正文',
      'phone': '手机号',
      'password': '密码',
      'captcha': '验证码',
      'countrycode': '国家区号',
      'ctcode': '国家区号',
      'email': '邮箱',
      'level': '音质',
      'key': '二维码标识',
      'qrimg': '包含二维码图片',
      'song': '曲名',
      'album': '专辑名',
      'artist': '歌手',
      'description': '简介',
      'commentId': '评论 ID',
      'voiceListId': '播客 ID',
      'categoryId': '分类 ID',
      'data': '数据',
      'uri': '官方接口路径',
    }[name] ??
    name;
