# LumaView2

**LumaView2** 是一款独立维护的 macOS 图片查看器，专注于快速浏览文件夹、
查看图片与相机信息，并提供原生液态玻璃界面。

[最新版本](https://github.com/emotionalKode/LumaView2/releases/latest) ·
[English](README.md) · [日本語](README.ja.md) ·
[变更记录](CHANGELOG.md)

## 二次开发声明

LumaView2 是在原版开源项目 **LumaView** 基础上修改并独立维护的二次开发版本，
不是原版 LumaView 的官方发行版，也不代表原项目及其维护者的立场。原项目的版权与署名
仍归原作者所有。本仓库继续遵守 MIT 许可证，相关归属见 [LICENSE](LICENSE) 和
[Tabler Icons 许可证](LumaView/Resources/Tabler-Icons-LICENSE.txt)。

## 功能

- 打开单张图片、文件夹、PDF 和 Sketch 文档，支持从访达打开或直接拖入窗口。
- 使用方向键、鼠标滚轮、触控板或工具栏浏览；放大后支持围绕指针缩放和抓手平移。
- 可分别设置鼠标缩放键与抓手键，并调整拖动缩放、滚轮翻图和鼠标滚轮灵敏度。
- 左键拖动窗口非控件区域或图片留白即可移动窗口；图片区域的拖动遵循当前缩放键与
  抓手键设置。
- 查看 EXIF 与相机信息、切换 HDR 显示、旋转、适合窗口、缩放、打印和播放动态图片。
- macOS 26 及更高版本使用原生液态玻璃窗口和控件；macOS 13–25 保留原有不透明界面。
- 支持浅色、深色与跟随系统外观、七种界面语言、自定义快捷键、默认看图软件设置，
  并以尊重隐私的方式检查更新。

## 支持的格式

常见格式包括 JPEG、PNG、HEIC/HEIF、TIFF、GIF、WebP、BMP 以及其他由 macOS
ImageIO 支持的图片格式，同时支持 PDF、多页 PDF 与 Sketch 文档。实际可用性取决于
系统版本及文件使用的编码。

## 系统要求与安装

- macOS 13 或更高版本
- 当前公开下载版本为 Apple Silicon `arm64` 构建
- 从[最新版本](https://github.com/emotionalKode/LumaView2/releases/latest)下载 ZIP，
  并同时下载 `.sha256` 文件核对完整性
- 将 `LumaView2.app` 移到“应用程序”后打开

本 Fork 的公开构建采用 ad-hoc 签名，未经 Apple 公证。如果首次打开被系统阻止，
请使用 **系统设置 → 隐私与安全性 → 仍要打开**。不要关闭系统级安全保护。

## 快捷键

打开 **LumaView2 → 设置 → 快捷键**，即可为文件、浏览、图像以及窗口命令录制、
清除或恢复键盘快捷键。默认键位包括：

| 操作 | 默认快捷键 |
| --- | --- |
| 打开 | `⌘O` |
| 上一张 / 下一张 | `←` / `→` |
| 放大 / 缩小 / 适合窗口 | `⌘+` / `⌘-` / `⌘0` |
| 向左 / 向右旋转 | `⌘[` / `⌘]` |
| 上一页 / 下一页 PDF | `Page Up` / `Page Down` |
| 移到废纸篓 | `Delete` |

点击快捷键按钮后直接按下新的组合键，按 `Esc` 取消录制。新组合与可修改命令冲突时，
需要明确选择“替换”；**全部恢复默认**可还原所有命令。`⌘Q` 与 `⌘W` 继续作为
macOS 标准应用快捷键保留。

## 设为默认看图软件

打开 **设置 → 默认应用**，选择希望由 LumaView2 作为可选默认程序打开的格式。
macOS 会保留用户当前设置，只有用户在访达或系统设置中明确确认后才会更改默认程序。

## 构建与项目文档

Xcode 工程包含 `LumaView` 应用方案、单元测试和 UI 测试。打包与发布要求见
[发布指南](docs/RELEASE.md)，实现说明见[开发文档](docs/README.md)，面向用户的改动
记录在 [CHANGELOG.md](CHANGELOG.md)。

可通过 [GitHub Issues](https://github.com/emotionalKode/LumaView2/issues) 提交可复现的问题。
