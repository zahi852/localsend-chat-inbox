# LocalSend 聊天接收版

**手机发过来的图，在电脑上像看聊天一样打开，抓住卡片就能拖走。**

用过 QQ「我的手机」的人，一打开就知道怎么用。手机传来的图片、文字、链接和文件，按时间出现在同一个窗口里。新图一到，直接从图片卡片拖进桌面、资源管理器，或支持接收文件拖放的微信、QQ 等应用。拖过去的是**原文件**，画面里的缩略图只是预览。

这是基于 [LocalSend 1.14.0](https://github.com/localsend/localsend/tree/v1.14.0) 的非官方 Windows 改造版，沿用原有局域网传输。手机端可以继续用原版 LocalSend。

![Windows 接收页：收发聊天流、插画预览、开放式输入区和设备栏](docs/screenshots/chat-inbox.png)

## 日常用起来有什么变化

| 你想做什么 | 在聊天窗口里怎么做 |
| --- | --- |
| 刚从手机发了一张图 | 新传输出现在底部。图片直接显示缩略图，卡片上能看到文件名、大小和状态。点开查看，或者抓住卡片直接拖走原图。 |
| 同时传了几十上百个文件 | 同一次传输叠成一张批量卡，能看到数量、总大小和几张缩略图。拖整张卡一次带走可用文件，展开后也能只拖其中一个。 |
| 发过来的是文字、链接或普通文件 | 文字可以划选和复制，链接可以点开。普通文件用类型图标区分，可打开原文件和所在位置。源文件移除后，卡片会提示并停用对应的拖出操作。 |
| 电脑也想回发点东西 | 在底部打字、粘贴，或拖入图片、文件和文件夹。拖入先加入草稿，附件可删。选好设备后按 Enter 或点「发送」，Shift+Enter 换行。 |
| 有几台设备都在线 | 单台设备自动选中。多台时沿用手选或上次发送的设备，或选中唯一可用的收藏设备。没有明确目标时，先点设备再发送。 |
| 想翻旧消息或多写几行 | 收在左，发在右，消息带设备标识和时间。翻历史时保留阅读位置。拖动中间分隔线就能调整输入区高度，界面跟随 LocalSend 的浅色和深色主题。 |

![批量文件卡片：同一次传输合并显示，支持整批拖出或展开单个取用](docs/screenshots/batch-cards.png)

截图在 Windows 演示窗口中实拍，使用示例设备和文件。插画来源见[截图署名](docs/screenshots/CREDITS.md)。

## 从源码试用

目前仓库提供 Windows 改造版源码。建议使用 Flutter 3.13.9（上游 1.14.0 的 CI 版本），并配置 Windows 桌面构建工具链。详见 [上游 Windows 构建说明](https://github.com/localsend/localsend/blob/v1.14.0/README.md#windows)。

```powershell
git clone https://github.com/zahi852/localsend-chat-inbox.git
cd localsend-chat-inbox/app
flutter pub get
flutter build windows
```

打开 Windows 构建输出中的应用，让电脑和手机连接同一局域网。先从手机端发一张图，再试试从接收卡片拖到桌面。多张图一起发，可以体验整批拖出。

**如果它让你少打开几次下载文件夹，欢迎点个 ⭐ Star。** 也欢迎分享你常用的接收场景，或反馈哪些应用接得住拖过去的文件。

## English

**A chat-style inbox for LocalSend on Windows.** See photos, links, text, and files as they arrive, with received and sent items on opposite sides. Drag the original file straight from its card into File Explorer or another app that accepts file drops. One transfer becomes one expandable batch card, and the resizable composer lets you send text and attachments back to a nearby device.

Unofficial fork of [LocalSend 1.14.0](https://github.com/localsend/localsend/tree/v1.14.0). Original copyright and MIT terms are in [LICENSE](LICENSE).
