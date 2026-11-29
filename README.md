# Aonia

Aonia 是一个离线优先的第三方网易云音乐客户端，支持本地曲库、在线搜索和账号社交功能。底部导航采用 iOS 26 风格的自绘液态玻璃，播放面板使用随专辑封面变化的毛玻璃背景。

## 下载与使用

1. 从 [GitHub Releases](https://github.com/coferkim/Aonia/releases/latest) 下载 Windows x64 便携包。`v1.0.0` 的文件名为 `Aonia-1.0.0-Windows-x64.zip`。
2. 解压整个 ZIP，双击 `aonia.exe`。运行时请保留同目录的 DLL 和 `data/`。
3. 点封面试听随包提供的《地表来信》，或点右上角的 `+` 导入本地音乐。使用在线曲库或社交功能时，请联网并按页面提示登录。

## 界面预览

![底栏拖动：透镜平滑追随，边缘挤压、整栏位移和松手回弹](docs/previews/navigation.gif)

[桌面主页](docs/previews/profile.png) · [窄屏主页](docs/previews/profile-mobile.png) · [笔记](docs/previews/profile-notes.png) · [朋友圈](docs/previews/friends.png) · [播放器](docs/previews/player.png) · [唱片室](docs/previews/desktop.png) · [导航实现与验证](docs/motion-audit.md)。社交截图使用示例账号与随包封面，不是实际用户数据。

## 功能

- **推荐、搜索、私信、主页**：推荐页保留本机曲库和推荐歌单。搜索页默认查找本机音乐，切到“网易云”并提交后才联网；空搜索下有“排行榜”和“喜欢的音乐”。本机收藏离线可用，切换收藏来源才读取账号喜欢的歌曲。
- **主页**：个人背景铺满卡片，居中展示头像、已有的挂件、昵称、会员及账号等级、关注和粉丝数。右上折角显示服务可提供的累计听歌时间，点击进入最近歌曲足迹、最近听过的专辑墙和可按年切换的年度记录。这些私有接口只在自己的主页调用。无权限或数据不足时不推算听歌时长。
- **歌单与笔记**：卡片下方可切换歌单和动态；笔记按发布者 ID 过滤，转发内容保留原作者，没有混入朋友圈的帖子。找人支持昵称和用户 ID。
- **私信与朋友圈**：私信页可切换收件箱与好友动态。会话保留未读数、历史分页、失败草稿和手动重试；好友头像可进入对应主页。
- **播放器**：点迷你播放器打开毛玻璃面板，专辑图在面板后柔化，中央封面、歌词和队列保持清晰。进度条支持鼠标拖动和键盘微调。
- **歌曲评论**：网易云歌曲行和播放器均有评论按钮，不需要先播放。可切换热门与最新、翻页，点评论头像进入作者主页。
- **音乐服务**：右上角的四格按钮保留全部 459 项功能，可按中文名称、模块名或原路径查找。云盘与头像上传使用系统文件选择器。功能目录的写操作提交前要求确认；聊天页只在主动点击发送时提交给当前收件人。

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

项目使用 Flutter 3.50.1 和 Dart 3.14。Windows 开发需要安装 Visual Studio 的“使用 C++ 的桌面开发”工作负载，并启用 Windows 开发者模式以创建插件符号链接。

```sh
flutter pub get
flutter run -d windows
flutter analyze
flutter test --coverage
dart run tool/coverage_summary.dart
flutter test --no-dds -d windows integration_test
```

发布时用 `flutter build windows --release` 构建，使用下列命令打包完整运行目录。脚本从 `pubspec.yaml` 读取版本号，输出 `build/releases/Aonia-<版本>-Windows-x64.zip`。

```powershell
powershell -ExecutionPolicy Bypass -File tool/package_windows.ps1
```

`flutter test` 包含接口契约、离线播放、导入、搜索、账号和表单流程，以及导航手势和渲染像素检查。`test/glass_nav_test.dart` 检查弹簧追随、快拖松手、悬浮过渡与留白、两端挤压和减少动态效果。`test/glass_render_test.dart` 在条纹背景上检查透明轨道的细节对比、边缘折射和透色，包括 125% 的桌面缩放。Windows 集成测试使用原生渲染器。

可在 Windows 重新导出本文的截图和动图（使用随应用提供的音频与封面、测试播放后端和系统字体，不需要账号）：

```sh
flutter test --dart-define=AONIA_PREVIEW_DIR=docs/previews tool/capture_previews.dart
```

历史账号与公开接口联调见[联调记录](docs/live-verification.md)。界面回归不向真实用户发送测试私信，也不验证在线服务的实时可用率。

## 许可证

项目按 [GPL-3.0](LICENSE) 发布。上游代码许可和封面摄影来源见 [第三方许可与素材署名](THIRD_PARTY_NOTICES.md)。三首音频可用 `dart run tool/render_sessions.dart` 重新生成。
