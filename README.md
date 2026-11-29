# Aonia

Aonia 是一个 Windows 和 Android 上的第三方网易云音乐客户端。打开即显示在线推荐；没有本地曲库、导入入口或内置试听曲。底部的液态玻璃导航支持点击、拖动、悬浮和减少动态效果。

## 安装

本次构建为 **1.1.0**。本地交付文件位于 `build/releases/`，已发布的历史版本见 [GitHub Releases](https://github.com/coferkim/Aonia/releases)。

| 平台 | 文件 | 使用方式 |
| --- | --- | --- |
| Windows x64 | `Aonia-1.1.0-Windows-x64.zip` | 解压整个目录后运行 `aonia.exe`，请保留同目录的 DLL 和 `data/`。 |
| Android 7.0 及以上 | `Aonia-1.1.0-Android.apk` | 打开 APK 安装；若系统询问，只给用于打开这个文件的应用「安装未知应用」权限。 |

## 使用

- **推荐与搜索**：游客可看公开推荐歌单和新歌；登录后优先展示账号的每日歌单和歌曲。首页右上角可直接搜索，搜索页还可打开排行榜及账号喜欢的音乐。
- **主页**：显示账号背景、头像和装扮。点关注或粉丝可浏览列表，再点头像进入对方主页。右上折角打开听歌足迹、唱片墙和年度记录；标题旁的设置按钮可选择跟随系统、浅色或深色，以及四种主题色。扫码授权成功后返回发起页。
- **听歌时长**：本人主页请求上游的 [`/listen/data/total`](https://github.com/NeteaseCloudMusicApiEnhanced/api-enhanced/blob/main/module/listen_data_total.js)，将 `data.totalDuration` 的秒数换算为小时，例如 5,400 秒显示为 1.5 小时。接口可能要求会员或额外权限；没有统计或请求被拒时不会把它算成零，也不使用歌曲数估算。
- **私信与朋友圈**：可切换会话和好友动态。点动态查看获赞数、回复及被引用的原文；点分享歌曲查看封面、播放或进入歌曲评论。主页笔记只展示当前资料页用户发布的内容。
- **播放与歌词**：点迷你播放器打开放大面板。进度和音量共用玻璃滑块，支持拖动和方向键。带时间戳的歌词随播放位置高亮、滚动，点某句即可跳到该句；没有时间戳的歌词按纯文本展示。
- **歌曲评论**：可切换热门和最新、翻页、点赞、回复或发送新评论。操作以服务端响应为准；发送失败会保留输入内容。

## 数据与隐私

客户端直接请求网易云服务，不依赖本地 API 服务器。图片来自官方 CDN。账号状态、用户隐私设置、版权及服务可用性会影响可见内容或播放权限。账号凭据仅保存在本次进程；主题偏好和专辑图缓存保存在系统应用数据目录。升级不会扫描或删除旧版导入的音乐。仓库中的离线 SDK 兼容接口不在客户端中启用。

## 构建与验证

本版使用 Flutter 3.50.1、Dart 3.14。Windows 需要带 C++ 桌面工作负载的 Visual Studio 和插件链接支持；Android 使用 JDK 21、Android SDK 36、Build Tools 36.0.0、NDK 28.2.13676358。

```powershell
flutter pub get
flutter analyze
flutter test
dart run tool/verify_public_music.dart
flutter build windows --release
./tool/package_windows.ps1
flutter build apk --release
```

发布 APK 前设置 `AONIA_ANDROID_SIGNING`，指向仓库外的 Java properties 文件（也可用已忽略的 `android/key.properties`）。必需字段为 `storeFile`、`storePassword`、`keyAlias`、`keyPassword`；相对密钥库路径以 properties 所在目录为准。此机器的签名配置和密钥库保存在 `%LOCALAPPDATA%\AoniaBuildTools\signing\`。**请私下备份整个目录，后续覆盖升级须使用相同证书，不要上传密钥或密码。** 未提供密钥时不会回退到调试签名。

公开接口探针只读，不会向实际账号发表评论或私信。1.1.0 的签名 APK 已在 Android API 36 模拟器冷启动，并加载了真实的游客推荐，见[发布包实测截图](docs/previews/android-release.png)。测试时模拟器沿用宿主机的网络代理，APK 没有内置代理。扫码返回、动态详情、评论写入、主题和播放交互使用模拟数据进行回归。其余界面预览也使用模拟数据，可用 `flutter test --dart-define=AONIA_PREVIEW_DIR=docs/previews tool/capture_previews.dart` 重新生成。

## 预览与许可

[桌面推荐](docs/previews/desktop.png) · [个人主页](docs/previews/profile.png) · [朋友圈](docs/previews/friends.png) · [播放器](docs/previews/player.png) · [导航动效](docs/previews/navigation.gif)

网易云接口适配基于 [api-enhanced 4.41.1](https://github.com/NeteaseCloudMusicApiEnhanced/api-enhanced/tree/23d9e9d7ee5dfeccfc3b15916ccd9da1f76d3ea4)。项目采用 [GPL-3.0](LICENSE)，第三方许可与预览素材来源见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
