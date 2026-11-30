<h1 align="center">Aonia</h1>

<p align="center"><strong>把歌词留在桌面，把音乐带在身边。</strong><br>
为 Windows 与 Android 设计的第三方网易云音乐客户端。</p>

<p align="center">
  <a href="https://github.com/coferkim/Aonia/releases/download/v1.3.2/Aonia-1.3.2-Windows-x64.zip"><strong>下载 Windows x64</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/coferkim/Aonia/releases/download/v1.3.2/Aonia-1.3.2-Android.apk"><strong>下载 Android APK</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/coferkim/Aonia/releases/tag/v1.3.2">1.3.2 发行说明</a>
</p>

<p align="center"><a href="docs/previews/discover.png"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/previews/discover-dark.png"><img src="docs/previews/discover.png" width="920" alt="Aonia 推荐页：左侧是私人 FM、播客与歌单，右侧是来自网易云的推荐歌单与新歌"></picture></a></p>

## 把一首歌，从主窗口拿出来

点开迷你唱片，再点右上角的双窗口图标，就能把播放器放到手边。**小窗留一句歌词，中窗像一张唱片封套，拉宽就是一页能点的歌词。** 在 Windows 上，即使主窗口最小化，浮窗也跟着实际播放位置切句；点前面的一行，音乐和高亮一起回到那里。

<p align="center"><a href="docs/previews/floating-spread-dark.png"><img src="docs/previews/lyrics-in-motion.gif" width="630" alt="宽屏浮窗中，左侧封套保持不动，右侧歌词连贯滚过三个不同的播放位置"></a><br><sub>宽窗歌词动效 · 周杰伦《晴天》</sub></p>

| 一眼看见正在唱哪句 | 移入再控制，移开就听歌 |
| :--- | :--- |
| <img src="docs/previews/floating-caption.png" width="326" alt="紧凑浮窗的封面、歌手与当前歌词"> | <img src="docs/previews/floating-hover.gif" width="350" alt="唱片封套下方的玻璃控制条随悬停展开，移开后收回"> |
| 缩小后给文字腾出整行。长短句交替，封面也不跳。 | 上一首、暂停、下一首从中间展开。鼠标离开两秒后收起。 |

## 今天，从哪首开始？

| 想做的事 | 在 Aonia 里 |
| :--- | :--- |
| **发现新歌** | 未登录也能听公开推荐、看榜单和找播客；登录后有每日推荐。私人 FM 在歌曲自然结束时，把新歌接进队列。 |
| **打理歌单** | 桌面侧栏收纳账号歌单。右键歌曲即可添加，手机用长按；也能创建或删除自建歌单。 |
| **从一首歌找到一个人** | 点歌手打开音乐人主页，从好友动态里点开分享的歌曲，或在歌曲评论里点赞、回复。 |
| **接着上次听** | 重启后恢复歌曲、进度、队列和播放方式，默认暂停。顺序、随机、单曲与歌单循环都可切换。 |

<details>
<summary><strong>在手机上看同一页</strong></summary>

窄屏把侧栏收为底部玻璃导航，推荐、搜索、私信和主页都在单手可及的位置。

<p align="center"><img src="docs/previews/discover-mobile.png" width="290" alt="窄屏推荐页与底部玻璃导航"></p>
</details>

## 白天与深夜，两种听法

<p align="center"><a href="docs/previews/now-playing-dark.png"><img src="docs/previews/now-playing-dark.png" width="860" alt="深色播放器实景：封面、音量与播放控制在左，歌词和队列在右"></a></p>

右上角的**三道滑杆**打开设置，不必先进入个人主页。选系统、浅色或深色，再配八种主题色和三档玻璃浓度。启用系统“减少动态效果”时，按钮、导航与浮窗会收起位移动画。[查看外观设置](docs/previews/settings.png)

## 安装与更新

- **Windows x64**：解压整个 ZIP，运行 `aonia.exe`。同目录的 DLL 和 `data/` 需要保留。
- **Android 7.0+**：安装 APK；使用与上一版相同的发布证书，可以覆盖升级。系统级桌面浮窗仅在 Windows 提供。
- **检查更新**：主程序每次启动检查 GitHub 最新稳定版。选择“30 天不再提示”不会关掉手动检查，随时可以在「设置 → 软件更新」点刷新。仓库目前为私有，检查时需[配置只读 GitHub 授权](docs/guide.md#数据与隐私)，下载安装包也需仓库访问权限。

<details>
<summary><strong>关于账号、播放权限与隐私</strong></summary>

网易云账号通过手机扫码登录。登录状态由 Windows DPAPI 或 Android Keystore 保护，应用不保存临时音频地址，不扫描本机曲库。能否播放或下载，由网易云的曲目授权和账号权益决定。项目与网易云音乐不存在官方隶属关系。

</details>

[使用与构建指南](docs/guide.md) · [真实账号验收](docs/live-verification.md) · [第三方许可](THIRD_PARTY_NOTICES.md) · [GPL-3.0](LICENSE)

由 [coferkim](https://github.com/coferkim) 发布。预览取自公开内容，封面与歌词归相应权利人所有。
