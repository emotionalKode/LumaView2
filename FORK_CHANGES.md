# LumaView2 相对原版的改动

本文记录 `emotionalKode/LumaView2` 相对原版
[`ixiehao/LumaView`](https://github.com/ixiehao/LumaView) 的实际代码改动。

## 基线与分支

- 原版仓库：`https://github.com/ixiehao/LumaView`
- Fork 仓库：`https://github.com/emotionalKode/LumaView2`
- 开发分支：`feature/trackpad-navigation-anchored-zoom`
- 上游基线：`9f97124`（v2.0.1 之后的上游 `main`）
- 功能实现提交：`1651401` — `Add configurable trackpad gestures and image transitions`
- 当前发布身份：**LumaView2 1.0.3**，Bundle ID
  `com.emotionalkode.lumaview2`，Build `4`
- 首次测试版标签：`v1.0.0-preview.1`
- 当前发布页：<https://github.com/emotionalKode/LumaView2/releases/tag/v1.0.3>
- 许可：继续使用原版 MIT License，保留原作者版权声明

本次二开专注于 **MacBook 触控板手势、画布与窗口体验、切图动画**。
没有重写原版的图片解码、文件夹索引、格式支持、缓存、打印或 PDF 核心逻辑。

## 发布身份与链接

- 应用显示名与“关于”窗口品牌改为 `LumaView2`。
- App 图标（512/1024）与应用内欢迎页、标题栏使用的 `LumaLogo` 已替换为黑猫像素风主视觉；三份打包资源均使用 128 色索引 PNG、不含透明通道，以接近无损的观感显著压缩体积。
- Xcode 目标与可执行文件内部仍沿用 `LumaView`，以保持上游构建脚本和测试宿主兼容；预览工作流会把产物 App 包重命名为 `LumaView2.app`。
- 更新检查、问题反馈、源代码与关于窗口链接改到 `emotionalKode/LumaView2` 和 `emotionalKode`。
- 当前 Fork 没有单独维护的网站，“网站”入口改为指向 Fork 仓库。
- README 中仍保留的原版下载链接只用于说明上游 2.0.1，不是本 Fork 的二进制。

## 1. 触控板画布与手势

原版使用 SwiftUI `ScrollView + MagnificationGesture`，缩放主要围绕布局中心，且滚动位置由 SwiftUI 隐式管理。这个 Fork 改用原生 AppKit
`TrackpadImageView` 接管画布绘制和触控板事件，同时保留外层 SwiftUI 状态栏、加载状态、无障碍信息和原有渲染管线。

### 鼠标锚定捏合缩放

- 双指捏合时，以鼠标指针下方的图像点为锚点放大或缩小。
- 视口使用显式 `zoom + 归一化中心点` 保存，不再依赖隐式滚动偏移。
- 同时适配横图、竖图、长截图、四种旋转和任意窗口尺寸。
- 可滚动轴允许平移到画布边缘；不足以滚动的轴保持居中。
- 捏合过程只更新原生画布，不逐帧触发解码；松手后把最终倍率提交给原有渲染任务。
- 手势取消、切换图片、旋转或离开窗口时不会保留半完成的缩放状态。

### 放大后的平移

- 倍率大于适合窗口时，双指滑动用于平移，并保留 AppKit 惯性滚动。
- 默认方向为“跟随手指”，即图片随双指移动方向移动。
- 可根据个人习惯改为“反向”。
- 自动兼容系统“自然滚动”开关，不因该偏好改变而出现方向不一致。
- 外部鼠标滚轮仍可用于平移放大后的图片。

### 双指滑动切换图片

- 默认使用上下滑动切图：
  - 向上滑：下一张
  - 向下滑：上一张
- 可在设置中改为左右滑动：
  - 向左滑：下一张
  - 向右滑：上一张
- 方向按物理手指移动归一化，自然滚动开启或关闭时行为一致。
- 灵敏度经过调整：方向锁定距离 6 点，主轴优势 1.25:1，累计 30 点即提交切换。
- 一次手势最多切换一张；松手后的惯性阶段不会继续触发第二张。
- 短距离误触、斜向、非选定主轴和普通鼠标滚轮不会触发切图。
- 新图片沿用原版已有的相邻图片预取、快速预览、过期任务取消和导航队列。

### 首尾边界反馈

- 在第一张继续“上一张”，或在最后一张继续“下一张”时，图片不循环。
- 画布中央显示短暂的胶囊提示：
  - “已经是第一张了！”
  - “已经是最后一张了！”
- 提示约 1.35 秒后自动淡出；重复触发会刷新计时，成功切图会立即清除。
- 提示不拦截点击、滑动或触控板手势，也不写入底部常态状态文字。
- 键盘方向键与触控板边界操作使用同一反馈。

## 2. 画布与统一窗口

### 画布默认比图片大 20%

- 画布宽高默认是图片显示尺寸的 1.2 倍。
- 多出的空间平均分配到图片四周，即每边约多出图片尺寸的 10%。
- 可在设置中把额外比例调为 0%–100%。
- “适合窗口”会把完整画布装入窗口；例如测试封面图在旧版适合窗口约为
  185%，加入 20% 画布后约为 154%，这是预留缓冲空间后的预期变化。
- 放大后可以平移到画布四周边缘，并看到缓冲区域。
- 缩放百分比继续表示图片相对源像素的显示比例，不包含额外画布的比例。

### 所有图片共用可配置的默认窗口大小

- 原版会依据每张图片的像素尺寸和横竖构图自动重塑窗口。
- 此 Fork 默认使用统一的 `700 × 480` 点内容区域。
- 切换横图、竖图、动画帧或混合方向 PDF 页面时，窗口外框保持不变。
- 旋转图片不再调整窗口大小，只改变固定画布中的图片方向。
- 用户手动拖动窗口边缘后的尺寸会被保留，切图、旋转和无关设置变化不会强制弹回默认值。
- 只有默认窗口宽度或高度设置本身变化时，现有文档窗口才会同步到新尺寸。
- 新窗口和多窗口都使用相同默认尺寸。
- 关闭最后一个剩余窗口后应用自动退出，Dock 图标同步消失；若还有其它文档或面板窗口则继续运行。

设置界面提供两种互补方式：

- **整体滑块**：常用宽度范围 560–1600 点，步进 20 点；拖动时按当前宽高比同步调整宽度和高度。
- **精确输入框**：宽度范围 560–4000 点，高度范围 380–4000 点，可独立设置比例或输入更大尺寸。
- 超出当前屏幕可见区域时自动收敛到安全尺寸。

## 3. 图片切换淡入淡出

- 默认启用“柔和淡入淡出”，持续 150ms，采用 ease-out 曲线。
- 切换时保留旧图的缩放、平移、旋转和画布比例，在固定窗口中原地淡出。
- 新图绘制在底层，旧图透明度由 100% 连续降到 0%，中间帧为真实混合画面。
- 可在设置中改为“无动画”。
- 只在呈现的图片 URL 变为另一张图片时播放。
- 以下情况不会重复播放：
  - 同一图片的预览升级为高清解码帧
  - GIF/WebP 内部动画帧
  - PDF 翻页
  - 缩放、平移、旋转
- 快速连续切图会立即开始新过渡，不建立等待队列。
- 开始捏合、双击适合窗口、放大后的平移或离开窗口会结束当前过渡。
- 系统开启“减少动态效果”时自动无动画切换。

### 一键直接更新

- 从 1.0.3 开始，检测到新版本后可在更新弹窗、更新横幅、设置和帮助菜单中选择“立即更新”，不再只打开下载页。
- 使用 GitHub Release API 返回的 arm64 ZIP SHA-256 digest 校验下载内容；解压后继续验证 Bundle ID、目标版本、递增的 Build、可执行文件、代码签名及 arm64 架构。
- 新 App 先复制到当前 App 同目录的隐藏暂存路径；独立 shell helper 等待旧进程退出后原子替换，失败会恢复备份，成功后自动重新打开。
- 只读 DMG、App Translocation、不可写目录或无效更新包都会保留当前版本并显示本地化错误。
- 提供独立更新进度面板：下载、校验、解压、准备安装、重启五个阶段。
- `1.0.3` 是首个带直接更新器的引导版本；已经安装的 `1.0.2` 仍需手动安装一次 `1.0.3`，之后才能一键更新到 `1.0.4` 及更新版本。

## 4. 设置项汇总

新增选项位于 `设置 → 通用`：

| 设置项 | 默认值 | 可选值 / 范围 | 存储键 |
| --- | --- | --- | --- |
| 放大后滑动方向 | 跟随手指 | 跟随手指 / 反向 | `luma.canvasPanDirection` |
| 切换图片手势 | 上下滑动 | 上下滑动 / 左右滑动 | `luma.trackpadNavigationAxis` |
| 图片切换动画 | 柔和淡入淡出 | 柔和淡入淡出 / 无动画 | `luma.imageTransitionStyle` |
| 画布比图片大 | 20% | 0%–100% | `luma.canvasPaddingPercent` |
| 默认窗口宽度 | 700 点 | 滑块 560–1600；输入 560–4000 | `luma.unifiedWindowContentWidth` |
| 默认窗口高度 | 480 点 | 380–4000，随滑块按比例变化 | `luma.unifiedWindowContentHeight` |

新增界面文字已同步加入原版支持的七种语言：英语、简体中文、法语、俄语、西班牙语、日语和韩语。

### 设置中的项目说明

- 设置导航新增第三个“关于”分页，与系统应用菜单中原有的关于窗口并存。
- 顶部使用应用图标、`LumaView2` 名称和从 Bundle 动态读取的版本/Build，不硬编码版本，也不显示预览、签名或公证状态。
- 正文采用简洁产品口吻，说明：
  - LumaView2 是长期独立维护的开源衍生项目，不是原版官方版本
  - 原版 LumaView 由 ixiehao 创建，二开从改进触控板浏览体验开始
  - emotionalKode 负责需求、设计取舍与真机测试，开发过程使用 AI 编码助手协助
  - 项目基于 ixiehao/LumaView 并遵循 MIT License
- 正文位于可滚动区域，支持文本选择，并为较长的法语、俄语等翻译保留空间。
- 页面提供五个固定来源链接：LumaView2 仓库与 Issues、原版仓库、原作者主页及 MIT License。
- 不增加网络请求、持久化设置或第三方依赖；应用菜单原有关于窗口及许可面板保持不变。
- 应用菜单“关于 LumaView2”窗口：
  - 移除版本行中的“复制版本”按钮，替换为调用现有 GitHub Release 检查器的“检查更新…”。
  - 简介改为“在 Mac 上简单流畅地看图。”，其余六种语言同步为等义的简洁文案。
  - Fork 的 GitHub Issues 已启用，“报告问题”链接恢复可用。

## 5. 主要代码变化

### 新增

- `LumaView/CanvasInteraction.swift`
  - 视口状态与锚定缩放几何
  - 画布缓冲、边界限制和平移
  - 双指切图识别器
  - 偏好设置枚举与淡入淡出进度函数
- `LumaView/InteractiveImageView.swift`
  - AppKit 原生触控板画布
  - 捏合、平移、惯性、切图手势
  - 旧/新图分层绘制和淡入淡出任务
- `tools/CanvasInteractionHarness.swift`
  - 可脱离完整 Xcode 运行的几何、识别器与画布设置检查
- `.github/workflows/trackpad-preview.yml`
  - 推送功能分支或手动触发时，在 macOS runner 构建 Apple Silicon 自签名预览 App 并上传产物
- `FORK_CHANGES.md`
  - 本说明

### 修改

- `LumaView/ImageCanvasView.swift`
  - 使用原生交互画布
  - 增加画布/窗口/手势/动画偏好接入
  - 增加画布中央的边界胶囊提示
- `LumaView/ImageBrowserStore.swift`
  - 首尾边界瞬态反馈及自动清除
  - 保留原导航队列和取消机制
- `LumaView/ImageBrowserStore.swift` 中的 `ViewerGeometry`
  - 适合窗口计算加入可配置画布倍率
- `LumaView/LumaViewApp.swift`
  - 移除按图片比例重塑窗口
  - 统一窗口尺寸的读取、校验、屏幕约束与实时应用
  - 键盘边界操作显示首尾反馈
- `LumaView/LumaSettingsView.swift`
  - 新增设置控件
  - 增加第三个“关于”分页
- `LumaView/SettingsAboutPane.swift`
  - 项目来源、动机、作者责任、AI 协助披露与五组来源链接
- `LumaView/DirectUpdateInstaller.swift`
  - GitHub digest 校验、ZIP 解压、候选 App 验证、安全替换、回滚及重启
- `LumaView/Localization.swift` 与七个 `Localizable.strings`
  - 新设置项和边界反馈本地化
- `LumaView/ImageCanvasView.swift` 的渲染状态
  - 用实际呈现的图片 URL 驱动切换动画，避免高清升级误触发
- `LumaViewTests/LumaViewCoreTests.swift`
  - 增加锚定缩放、四种旋转、画布缓冲、边界、手感阈值、首尾提示、统一窗口及淡入淡出进度回归
- `docs/DEVELOPMENT.md`、`docs/QA.md`
  - 记录实现约束、验证方法和真机手势检查表

## 6. 验证状态

### 已在本地完成

- Swift 5、macOS 12 部署目标、完整严格并发类型检查通过。
- 使用本机 Command Line Tools 与 `MacOSX26.5.sdk` 成功编译完整 arm64 应用。
- `CanvasInteractionHarness.swift` 的几何、旋转、锚定、画布缓冲、平移方向与手势识别检查通过。
- 离屏渲染逐帧采样验证顺时针、逆时针旋转方向。
- 离屏渲染逐帧采样验证淡入淡出：旧红图连续经过多帧混合色后变为蓝图；无动画时立即切换。
- 实际启动临时开发版验证：
  - 工具栏缩放与旋转
  - 固定窗口下切换横竖构图
  - 画布 20% 留白
  - 设置实时更新与滑块联动
  - 首尾提示居中显示、自动消失且不重复写入底部状态栏
- `project.pbxproj`、YAML、七种语言键集合及 `git diff --check` 通过。

### GitHub 与发布状态

- GitHub Actions 的 `Validate x86_64` 已在实现提交 `e2b1519` 上通过核心测试与
  Release 构建；后续 `600d7cf` 只调整预览工作流 runner。
- 托管 Apple Silicon `Validate arm64` 两次在 GitHub 的 15 分钟分配窗口内
  未获得 runner 而取消，因此不能宣称托管 arm64 XCTest 已通过。
- `LumaView2 release build` 已在 `macos-15-intel` runner 上交叉编译 arm64
  并成功上传；产物已校验为 Mach-O arm64、ad-hoc 签名有效，Bundle ID、
  版本、Build、最低系统与 AppIcon 均正确。
- `v1.0.3` Release 资产 `LumaView2-1.0.3-macOS-arm64-adhoc.zip` 为
  1,934,152 字节，GitHub digest 与发布 SHA-256 均为
  `51637e2bf9f843739d2aeee98da151b6f8c7ca6aeaa3f4d26a885354ff9b2347`。
- 本机没有完整 Xcode，因此未在本地执行完整 `xcodebuild` XCTest / XCUITest。
- 触控板最终手感、真实惯性强度和不同 macOS 版本上的手势阶段仍需真机继续验收。

## 7. 尚未改动的原版部分

- 图片格式、RAW、GIF/WebP、PDF、Sketch 解码路径与内存上限
- 文件夹索引、排序、导航预取与缓存预算
- 图片信息、EXIF、打印、废纸篓、默认应用设置
- 工具栏 Tabler 图标、安装包背景和上游网站素材仍沿用原项目，需遵守原许可与品牌边界
- 安装包脚本、上游网站静态文案与官网下载链接尚未全面改造成 LumaView2 专属版本

当前已发布未公证的 Apple Silicon 1.0.3；经过 Apple 公证的正式稳定版仍需 Developer ID
签名、Apple 公证、Gatekeeper 检查和 Intel/macOS 12 真机验证。
