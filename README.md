# LocalSend 聊天接收版

**手机发过来的图，在电脑上像看聊天一样打开，抓住卡片就能拖走。**

## 下载 Windows 成品

**[下载 Windows 64 位安装包（EXE）](https://github.com/zahi852/localsend-chat-inbox/releases/latest/download/LocalSend-Chat-Inbox-1.1.0-windows-x64-setup.exe)** · [便携版（ZIP）](https://github.com/zahi852/localsend-chat-inbox/releases/latest/download/LocalSend-Chat-Inbox-1.1.0-windows-x64-portable.zip) · [发布说明](https://github.com/zahi852/localsend-chat-inbox/releases/latest)

适用于 Windows 10/11 x64。安装包直接双击运行，安装完成后从开始菜单打开。便携版解压整个文件夹，再双击 `localsend_app.exe`。如果电脑已开启原版 LocalSend，先退出它，避免两份程序争用同一个接收端口。

手机和电脑连到同一局域网，用手机端 LocalSend 发一张图，然后从电脑接收卡片把原图拖到桌面。多张图一起发，可以体验整批拖出。

这个项目是从一个每天都会碰到的麻烦开始的。手机刚发来一张照片，我想把它拖进 AI 对话框问个问题，却得先去接收文件夹，在一堆旧图和陌生文件名里找刚到的那一张。

所以我把 Windows 的接收页做成了像 QQ「我的手机」一样的聊天窗口。手机传来的照片、文字、链接和文件按时间排好，新图一到就在底部看到。抓住图片卡片，可以把**原文件**直接拖到桌面、资源管理器，或支持接收文件拖放的 AI 对话框、微信、QQ 等应用。遇到一批图，也可以抓住一张批量卡整批拖走。

这是基于 [LocalSend 1.14.0](https://github.com/localsend/localsend/tree/v1.14.0) 的非官方 Windows 改造版，沿用原有局域网传输。手机端可以继续用原版 LocalSend。

![晴空蓝白灰：浅灰聊天画布、冰蓝发送气泡与一体化顶栏](docs/screenshots/chat-inbox.png)

## 日常用起来有什么变化

| 你想做什么 | 在聊天窗口里怎么做 |
| --- | --- |
| 刚从手机发了一张图 | 新传输出现在底部。图片直接显示缩略图，卡片上能看到文件名、大小和状态。点开查看，或者抓住卡片直接拖走原图。 |
| 同时传了几十上百个文件 | 同一次传输叠成一张批量卡，能看到数量、总大小和几张缩略图。拖整张卡一次带走可用文件，展开后也能只拖其中一个。 |
| 发过来的是文字、链接或普通文件 | 文字可以划选和复制，链接可以点开。普通文件用类型图标区分，可打开原文件和所在位置。源文件移除后，卡片会提示并停用对应的拖出操作。 |
| 电脑也想回发点东西 | 在底部打字、粘贴，或拖入图片、文件和文件夹。拖入先加入草稿，附件可删。选好设备后按 Enter 或点「发送」，Shift+Enter 换行。 |
| 有几台设备都在线 | 单台设备自动选中。多台时沿用手选或上次发送的设备，或选中唯一可用的收藏设备。没有明确目标时，先点设备再发送。 |
| 想翻旧消息或多写几行 | 收在左，发在右，同一设备的连续消息会合并显示设备标识。翻历史时保留阅读位置。拖动中间分隔线就能调整输入区高度。 |

## 三套内置外观

默认使用晴空蓝白灰，也可以在「设置 → 外观」切换到瓷白雾蓝或午夜石墨蓝。侧栏、聊天区、发送区和一体化顶栏一起换色，重启后保留选择。

| 瓷白雾蓝 · 批量卡片 | 午夜石墨蓝 · 夜间收发 |
| --- | --- |
| ![瓷白雾蓝下的批量文件卡](docs/screenshots/batch-cards.png) | ![午夜石墨蓝下的聊天接收页](docs/screenshots/midnight.png) |

截图在 Windows 演示窗口中实拍，使用示例设备和文件。插画来源见[截图署名](docs/screenshots/CREDITS.md)。

## 一份文件，一处清理

- **原文件只落在接收目录。** 聊天窗口直接读取这份文件来预览、打开和拖出。同一次接收不会因为展示聊天卡片，再往别的文件夹存一份。
- **缩略图只在内存中缓存。** 图片按显示尺寸降采样。Windows 的图片缓存上限为 100 MiB，超出时自动淘汰较久未用的预览。聊天页不会在磁盘上生成另一套小图。
- **清理时找同一个目录。** 点接收页右上角的文件夹图标，找到并删除原文件，卡片会显示「文件已移除」。也可以从旁边的历史入口清除记录。历史保存的是时间、文件路径、文本消息等信息，清理记录与清理原文件可以分别操作。

同一张图重新发送时会作为新传输保存。拖到其他应用后，如果对方选择导入或另存，其生成的副本由对方管理。

**如果它让你少打开几次下载文件夹，欢迎点个 ⭐ Star。** 也欢迎分享你常用的接收场景，或反馈哪些应用接得住拖过去的文件。

## English

**A chat-style inbox for LocalSend on Windows.** See photos, links, text, and files as they arrive, with received and sent items on opposite sides. Drag the original file straight from its card into File Explorer or another app that accepts file drops. One transfer becomes one expandable batch card, and the resizable composer lets you send text and attachments back to a nearby device.

Choose Sky, Porcelain, or Midnight in **Settings → Appearance**. [Download the Windows installer or portable ZIP](https://github.com/zahi852/localsend-chat-inbox/releases/latest).

Unofficial fork of [LocalSend 1.14.0](https://github.com/localsend/localsend/tree/v1.14.0). Original copyright and MIT terms are in [LICENSE](LICENSE).
