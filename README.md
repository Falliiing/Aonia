# Aonia

Aonia 是一个离线优先的 Flutter 音乐客户端。打开就是唱片室，点封面上的播放键即可试听；右上角的 `+` 用来导入自己的音乐。没有 Node.js 运行时、HTTP 中转服务或需要填写的 API 地址。

## 运行

```sh
flutter pub get
flutter run -d windows
```

构建可分发版本用 `flutter build windows --release`。可执行文件位于 `build/windows/x64/runner/Release/aonia.exe`；分发时需保留同目录的 DLL 和 `data/`。Android 工程可用 `flutter run -d <设备 ID>` 启动，本次验证平台为 Windows。

- **唱片室**：内置原创环境音乐 EP《地表来信》，三首音频和封面都随应用提供。可滑动或使用箭头换封面。
- **曲库与喜欢**：支持多选导入、内容去重、离线搜索和收藏；收藏与本地文件重启后仍保留。
- **播放器**：点迷你播放器展开唱片、歌词和队列，可以拖动进度、暂停和切歌。内置纯音乐无歌词，本地曲目读取标签内的歌词。
- **网易云搜索**：搜索面板默认在本机查找。切到“网易云”并提交才会发起搜索，播放云端曲目及读取其歌词时直连官方服务；无授权音源会提示并保留原曲目。
- **我的、找人、私信**：底栏“我的”显示当前账号的主页和歌单，未登录时可扫码。“找人”支持昵称或用户 ID；点用户进入主页，点“发私信”进入单人会话。“我的 → 私信”显示收件箱和未读数，支持查看更早的消息。发送被拒绝时保留草稿，不自动重发。
- **歌曲评论**：网易云歌曲行和播放器均有评论按钮，不需要先播放。可切换热门与最新、翻页，点评论头像进入作者主页。
- **音乐服务**：右上角的四格按钮保留全部 459 项功能，可按中文名称、模块名或原路径查找。云盘与头像上传使用系统文件选择器。功能目录的写操作提交前要求确认；聊天页只在主动点击发送时提交给当前收件人。

[桌面截图](docs/previews/desktop.png) · [窄屏截图](docs/previews/mobile.png) · [水滴折射实拍](docs/previews/water.png) · [播放器截图](docs/previews/player.png) · [动效复查记录](docs/motion-audit.md)

## 数据在哪里

| 操作 | 数据来源 |
| --- | --- |
| 导入、搜索、收藏、读取歌词、播放已导入的歌曲 | 本机文件和曲库索引，可断网使用 |
| 通过 Dart 接口查看已缓存的公开专辑、歌单等元数据 | 本机缓存，未命中不自动联网 |
| 歌曲封面 | 本地导入时提取内嵌封面；旧曲库可从音频副本恢复。在线浏览时读取官方专辑缩略图并缓存在本机；离线“喜欢”只读缓存，没有图时显示唱片图标 |
| 扫码登录、主页、私信、评论、在线歌单、云盘、搜索与授权音源 | 用户打开相应在线页面或主动提交后直连网易云，受服务、账号、用户隐私设置及版权限制；打开功能目录或输入搜索词不发起请求 |

## 本地调用

```dart
import 'dart:io';
import 'package:aonia/api/netease.dart';

Future<void> addFavorite(Directory appData, File audio) async {
  final music = NeteaseMusic.local(appData);
  try {
    final track = await music.library!.importFile(audio);
    await music.call(NeteaseEndpoint.like, {'id': track.id});
    final result = await music.playlistTracks(LocalMusicLibrary.favorites);
    print(result['body']['songs']);
  } finally {
    music.close();
  }
}
```

导入会把音频复制到 `media/` 并按内容去重；删除原文件不影响曲库副本。歌名、歌手、专辑、时长和歌词可从文件标签读取。`playbackUrl` 返回 `file:` 地址，不会开始播放。Flutter 中使用 `lib/library/native_audio.dart` 的 `openLocalPlayer()`，调用 `importSelection()` 选择文件、`play(track)` 交给原生引擎播放，结束时 `close()`。解码格式取决于平台。

只有 `NeteaseMusic(offline: false)` 或 `NeteaseMusic.local(directory, offline: false)` 才启用直连。`local:` 曲目在直连模式下仍从本机读取；混合本地和远端 ID 的请求会被拒绝。账号会话只存在内存中，公开元数据缓存不保存凭据或已识别的临时播放地址。

所有模块既可通过命名方法调用，例如 `music.operations.playlistCreate({'name': '沿岸', 'privacy': '10'})`，也可按路径调用，例如 `music.callRoute('/playlist/track/all', {'id': playlistId})`。这两种写法都在本机分派到同一份 Dart 实现，不会向本地端口发送 HTTP 请求。

## 移植范围

基于 [NeteaseCloudMusicApiEnhanced/api-enhanced 4.41.1](https://github.com/NeteaseCloudMusicApiEnhanced/api-enhanced/tree/23d9e9d7ee5dfeccfc3b15916ccd9da1f76d3ea4)。459 个模块均有 Dart 调用入口，其中 428 个模块按上游逻辑翻译，31 个多步流程、资源操作等单独实现。完整目录在 `lib/api/netease_endpoint.dart`，许可在 `THIRD_PARTY_NOTICES.md`。

参数和操作流程参考[接口文档](https://docs-neteasecloudmusicapi.focalors.ltd/)。`dart run tool/sync_feature_catalog.dart <上游Git仓库路径> --check` 可用固定提交核对所有模块、路由（含特殊路径）、表单目录与 SDK 命名方法，无需运行上游 JavaScript。

这是客户端移植，不是 Express 服务的复刻。没有外部解锁音源、代理域名或 IP 伪装。需要安全验证的操作使用调用方提供的 `VerificationProvider`；广告权益操作需要实际广告回调凭据。云端账号及版权操作不能在离线模式下模拟成功。

## 验证

开发环境：Flutter 3.50.1、Dart 3.14。Windows 构建原生插件通常需要开发者模式，Android 需要配置 Android SDK。

```sh
flutter pub get
flutter analyze
flutter test --coverage
dart run tool/coverage_summary.dart
flutter test --no-dds -d windows integration_test
```

517 项单元及组件测试通过。`test/fixtures/modules_4_41_1.json` 保存上游生成的 1,281 个有效对照样本，覆盖 428 个翻译模块。另有 459 项命名方法与目标模块的逐项分派断言，以及扫码、认证、文件选择、播放控制和转场测试。新增了主页与歌单联动、评论排序和游标、会话与草稿重试、防重复发送、在线封面缓存与 ID3 封面恢复等用例。

| LCOV 行覆盖范围 | 已执行 / 可执行 | 覆盖率 |
| --- | ---: | ---: |
| Dart API、命名方法与协议 | 5,787 / 5,829 | 99.28% |
| 本地曲库与播放控制 | 224 / 224 | 100% |
| 唱片室数据、封面与播放协调 | 383 / 387 | 98.97% |
| 音乐服务目录与社交流程 | 393 / 409 | 96.09% |
| 合计 | 6,787 / 6,849 | 99.09% |

统计不含 UI、工具和原生插件桥接，不代表分支覆盖率或线上可用率。Windows 集成测试覆盖原生 WAV 播放、应用内服务与导入播放流程、导航水滴的像素位移与背景更新。文件选择结果由测试注入；窄屏及大字号使用 Flutter 视口测试，未做 Android 真机验收。

公开接口本次实测了专辑图解码、热门及最新评论、用户搜索和公开主页。之前的真实账号联调覆盖扫码、本人主页、歌单、搜索、歌词、授权音源及可撤销的写入；见[联调记录](docs/live-verification.md)。私信发送、拒收与重试使用模拟收件人验证；未向真实用户发送测试消息，也未对全部接口作线上验证。

封面摄影来源见 [素材署名](THIRD_PARTY_NOTICES.md)。三首音频可用 `dart run tool/render_sessions.dart` 重新生成，无需联网。
