# Aonia

Aonia 是一个 Windows 和 Android 上的第三方网易云音乐客户端。打开即显示在线推荐；没有本地曲库、导入入口或内置试听曲。窄屏用底部液态玻璃导航，宽屏时同一条导航向左上变形成侧栏，主内容随之右移。两种布局都支持拖动、悬浮、键盘和减少动态效果。

## 安装

本次构建为 **1.2.0**。本地交付文件位于 `build/releases/`，发行版见 [GitHub Releases](https://github.com/coferkim/Aonia/releases)。

| 平台 | 文件 | 使用方式 |
| --- | --- | --- |
| Windows x64 | `Aonia-1.2.0-Windows-x64.zip` | 解压整个目录后运行 `aonia.exe`，请保留同目录的 DLL 和 `data/`。 |
| Android 7.0 及以上 | `Aonia-1.2.0-Android.apk` | 打开 APK 安装；若系统询问，只给用于打开这个文件的应用「安装未知应用」权限。 |

## 使用

- **推荐与搜索**：游客可看公开推荐歌单和新歌；登录后优先展示账号的每日歌单和歌曲。首页右上角可直接搜索，搜索页还可打开排行榜及账号喜欢的音乐。
- **主页**：显示账号背景、头像和装扮。点关注或粉丝可浏览列表，再点头像进入对方主页。右上折角打开听歌足迹、唱片墙和年度记录；标题旁的设置按钮可选择跟随系统、浅色或深色，以及四种主题色。扫码授权成功后返回发起页。
- **听歌时长**：本人主页请求上游的 [`/listen/data/total`](https://github.com/NeteaseCloudMusicApiEnhanced/api-enhanced/blob/main/module/listen_data_total.js)，将 `data.totalDuration` 的秒数换算为小时，例如 5,400 秒显示为 1.5 小时。接口可能要求会员或额外权限；没有统计或请求被拒时不会把它算成零，也不使用歌曲数估算。
- **私信与朋友圈**：可切换会话和好友动态。点动态查看获赞数、回复及被引用的原文；点分享歌曲查看封面、播放或进入歌曲评论。主页笔记只展示当前资料页用户发布的内容。
- **桌面侧栏**：点顶部头像进入个人主页。六项入口依次是推荐、个人红心（私人 FM）、排行榜、播客、最近播放、我的音乐云盘。FM 可换一批；播客可打开节目并播放；最近播放和云盘直接读取登录账号的数据。搜索、私信与朋友圈在顶部工具区，窄屏仍保留推荐、搜索、私信和主页四项。
- **歌单**：侧栏下半部单独滚动，选中背景在歌单行间连续滑动。点歌单可在右侧播放；加号可建私密歌单。右击歌曲或在触屏长按可添加到自己的歌单。删除自建歌单需要确认，收藏的歌单和系统歌单没有删除入口。
- **播放器**：播放时迷你唱片旋转。中央控制上一首、播放和下一首；拖动细轨可查看目标时间，悬浮、按住或键盘聚焦时才显示玻璃滑块。右侧队列、音量、更多三个图标打开弹窗。更多中可切换音质、复制链接、保存授权下载；下载权限取决于歌曲和账号。
- **全屏与歌词**：点唱片展开底部面板。浮条与面板共用导航栏的实时玻璃着色器，沿圆角折射，面板中心加深散射以便阅读歌词。展开面板只常驻播放进度，点扬声器才弹出音量。点全屏图标（窄屏在“更多”里）进入全屏。宽屏左侧为随指针倾斜的封面和进度，右侧为可点击跳播的同步歌词。按 Esc 或退出按钮返回；Windows 保留原窗口的位置与大小。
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

真实账号的只读验收可运行 `dart run tool/verify_live_login.dart <新的临时目录> --inspect-ui`。用网易云音乐扫描临时目录中的 `login.png` 并确认，进程会读取私人 FM、最近播放、云盘、账号歌单、歌词和授权播放地址，并检查侧栏头像、歌单封面和主页背景是否实际画出。官方图片节点不可用时会重试同一图片的官方备用节点。测试报告不包含账号名、歌单名、Cookie 或截图；请勿把二维码提交到仓库。创建、删除和添加等写操作只在受控测试中回归。

## 预览与许可

当前版本实景：[桌面侧栏与迷你播放条](docs/previews/sidebar-player.png) · [深色玻璃歌词面板](docs/previews/lyrics-glass.png)。图中为网易云公开榜单，专辑封面和歌词归相应权利人所有。

要在本机查看当前版本的浅色和深色实景预览，可将环境变量 `AONIA_PUBLIC_PREVIEWS` 指向一个输出目录，再运行 `flutter test tool/render_public_player.dart`。它打开公开排行榜、请求歌曲的授权播放地址并渲染迷你条及展开的歌词面板，不读取私人账号也不出声。

以下为早期版本的样例预览：[推荐](docs/previews/desktop.png) · [个人主页](docs/previews/profile.png) · [朋友圈](docs/previews/friends.png) · [播放器](docs/previews/player.png) · [底栏动效](docs/previews/navigation.gif)。样例不使用真实账号的私有数据。

网易云接口适配基于 [api-enhanced 4.41.1](https://github.com/NeteaseCloudMusicApiEnhanced/api-enhanced/tree/23d9e9d7ee5dfeccfc3b15916ccd9da1f76d3ea4)。项目采用 [GPL-3.0](LICENSE)，第三方许可与预览素材来源见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
