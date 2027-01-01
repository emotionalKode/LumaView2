# Changelog

All notable user-facing changes are recorded here. Version numbers follow
`MAJOR.MINOR.PATCH`; a release tag must be `vX.Y.Z` and match the app's
marketing version.

## Fork changes — based on upstream `9f97124`

This fork adds configurable trackpad gestures, pointer-anchored pinch zoom,
canvas buffering, unified window sizing, transient first/last-image feedback,
and a 150 ms crossfade transition. The complete inventory, defaults, storage
keys, affected files, and verification status are recorded in
[FORK_CHANGES.md](FORK_CHANGES.md).

原版发布历史从下面开始保留不变；本 Fork 相对原版 `9f97124` 的完整改动见
[FORK_CHANGES.md](FORK_CHANGES.md)。

## LumaView2 1.4.3 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Fix HDR incorrectly reporting “Display unavailable” on capable displays.
  Capability is now determined from the screen's potential EDR headroom,
  which is defined before any render context requests EDR.
- Bootstrap HDR from that capability, request extended dynamic range only when
  an active HDR image is actually drawn, and let QuartzCore map it against the
  live current headroom. The current headroom is no longer misused as a
  prerequisite for enabling EDR.

### 简体中文

- 修复具备 EDR 能力的显示器被错误判断为“显示器不可用”的问题；设备能力现在使用不依赖渲染上下文的 EDR 潜力值判断。
- HDR 图层会在真正绘制活跃 HDR 图片时请求扩展动态范围，再由 QuartzCore 根据实时 headroom 映射；不再错误地把“当前 headroom”作为启用 EDR 的前置条件。

## LumaView2 1.4.2 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Fix the 1.4.1 HDR monitoring regression that could leave an HDR photo stuck
  on “Display unavailable” after opening Image Information, menus or another
  temporary key window.
- Continue observing EDR availability for every active, visible and
  non-minimized document window, even while a popover temporarily owns
  keyboard focus. Headroom recovery and SDR fallback still invalidate cached
  Metal drawables automatically.

### 简体中文

- 修复 1.4.1 中打开图片信息、菜单或其他临时主窗口后，HDR 图片一直停留在“显示器不可用”的监控回归。
- 只要应用活跃、文档窗口可见且未最小化，即使浮层暂时持有键盘焦点也会继续检测 EDR 可用性；headroom 恢复或降回 SDR 时仍会自动清除 Metal 缓存并重绘。

## LumaView2 1.4.1 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Fix HDR appearing unchanged when a display reports EDR headroom
  unavailable immediately after launch, wake, activation, or an HDR mode
  transition. LumaView2 now observes the availability threshold and redraws
  automatically when headroom becomes available or falls back to SDR.
- Invalidate cached HDR Metal drawables after display and window lifecycle
  changes so the live environment is sampled again.
- Limit HDR monitoring to the active, visible key document window and stop it
  for background, occluded, or minimized windows to avoid unnecessary wakeups.
- Prevent duplicate Workspace observers and background HDR windows reacting to
  application-wide display events.

### 简体中文

- 修复显示器在启动、唤醒、应用激活或 HDR 模式切换后暂时未提供 EDR headroom 时，HDR 开关状态变化但画面亮度不变的问题；headroom 恢复或降回 SDR 时会自动重绘。
- 显示器和窗口生命周期变化后清除 HDR Metal drawable 缓存，重新读取实时显示环境。
- 仅在活跃、可见且为主窗口的文档窗口中监控 HDR，后台、被遮挡或最小化窗口立即停止检查，避免不必要唤醒。
- 避免重复注册系统 Workspace 通知，并阻止后台 HDR 窗口响应应用级显示事件。

## LumaView2 1.4.0 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Align the red Move to Trash toolbar button with the native controls on the
  right, immediately before Image Information.
- Require an explicit confirmation for every Move to Trash action. Previously
  saved acceptance preferences no longer skip the prompt.
- Animate confirmed removal with a 160 ms fade and subtle scale-down, then use
  the existing next-image transition. Reduced Motion keeps only the fade.
- Play the user's configured macOS alert sound after the file has successfully
  moved to Trash. Failed operations restore the image without a success sound.

### 简体中文

- 将红色“移到废纸篓”按钮移到右侧原生工具组，与信息按钮等控件保持一致。
- 每次删除都必须重新确认，不再因历史偏好而自动跳过提示。
- 确认后用 160 ms 淡出和轻微缩小表示删除；开启“降低动态效果”时只淡出，随后沿用下一张图片的切换动画。
- 文件成功进入废纸篓后播放用户设置的 macOS 系统提示音；失败时恢复图片且不播放成功音效。

## LumaView2 1.3.3 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Add a **Shortcuts** settings tab for recording, clearing, conflict-replacing,
  and restoring shortcuts across file, browsing, image, and window commands.
  Bindings persist across launches and update menus and keyboard handling
  immediately.
- Reduce the wheel-sensitivity, canvas-padding, and window-size sliders to a
  compact native size that fits the settings rows.
- Add a native centered toolbar Move to Trash button with a red icon, system
  glass, hover/press feedback, validation, and overflow behavior.
- Raise the minimum supported system to macOS 13. Rewrite the README files for
  LumaView2 and retain only the required derivative-development and license
  attribution.

### 简体中文

- 新增 **快捷键** 设置选项卡，可录制、清除、处理冲突并恢复文件、浏览、图像和窗口命令的快捷键；设置跨启动保存，并立即更新菜单与键盘响应。
- 缩小滚轮灵敏度、画布留白和窗口尺寸滑块，使用与设置行更协调的小型原生控件。
- 在工具栏中央加入原生“移到废纸篓”按钮，使用红色图标、系统玻璃、悬停与按压反馈，并支持状态校验和工具栏溢出。
- 最低支持系统提升到 macOS 13；重写 LumaView2 的 README，仅保留必要的二次开发声明与许可归属。

## LumaView2 1.3.2 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Drag the document window from any non-control part of its glass frame,
  including blank canvas, welcome/loading pages, image margins, status
  surfaces, and the titlebar/toolbar background.
- The bitmap itself remains interactive only when button-drag zoom is enabled.
  With left-button zoom, left-drag zooms; with left-button hand mode, left-drag
  pans. Disabling button-drag zoom makes left-drag over the bitmap move the
  window instead.
- Preserve right-button actions, double-click Fit, and normal clicks or drags
  on buttons, PDF controls, sliders, checkboxes, menus, and other controls.

### 简体中文

- 按住左键拖动主窗口玻璃框架内任意非控件区域即可移动窗口，包括画布留白、欢迎与加载页面、图片周围留白、状态区域背景以及标题栏和工具栏空白。
- 只有实际绘制图片的区域会在启用鼠标拖动缩放时操作图片：左键设为缩放键时继续拖动缩放，左键设为抓手时继续平移；关闭拖动缩放后，在图片上按住左键拖动也会改为移动窗口。
- 右键功能、双击适合窗口，以及按钮、PDF 控件、滑块、复选框、菜单等交互控件保持原有操作，不会被窗口拖动截获。

## LumaView2 1.3.1 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Keep the titlebar and unified toolbar on the same continuous native glass
  surface as the rest of the window instead of leaving the top of the window
  fully transparent.
- Place one full-window glass layer below the entire AppKit window frame so
  titlebar controls, toolbar items, content, and corner clipping share one
  material pass.

### 简体中文

- 修复标题栏和统一工具栏完全透明的问题，使窗口顶部与下方内容区处于同一块连续的液态玻璃表面。
- 将唯一的整窗原生玻璃层放到 AppKit 窗口框架最底层，使交通灯、工具栏、页面内容和圆角裁切共享同一次材质渲染。

## LumaView2 1.3.0 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Replace the opaque window backgrounds with native macOS 26 Liquid Glass
  across the full document window, Settings, and About interfaces.
- Let the desktop and windows behind LumaView show through the complete window
  surface while keeping the displayed image itself sharp and unmodified.
- Move the bottom image/PDF status controls and navigation-boundary notices to
  native glass. Buttons, pickers, sheets, menus, alerts, and the unified
  toolbar continue to use their system liquid-glass appearances.
- Preserve the established opaque windows and material capsules on macOS
  12–25. The minimum supported system remains macOS 12.

### 简体中文

- 将主看图窗口、设置窗口和关于窗口原本的不透明背景整体替换为 macOS 26 原生液态玻璃。
- 整个窗口框架可以看到并折射后方桌面与其他窗口，同时保持实际显示的图片清晰、不被模糊处理。
- 图片与 PDF 底部状态控制区和浏览边界提示也切换为原生玻璃；按钮、选择器、表单、菜单、弹窗和统一工具栏继续使用系统液态玻璃外观。
- macOS 12–25 保留原有不透明窗口与材质胶囊；最低支持系统仍为 macOS 12。

## LumaView2 1.2.0 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Add native macOS 26 Liquid Glass support to transient update and
  multi-window status overlays. The image canvas and settings content remain
  opaque so image colors and form readability are not affected.
- Coordinate adjacent glass overlays with the system container. Update actions
  and dismissal controls provide their own interaction feedback without making
  static status text appear clickable.
- Preserve the established materials, spacing, and window behavior on macOS
  12–25. The deployment target remains macOS 12 and no compatibility override
  is enabled.
- Packaging correction: repackaged the release ZIP with the expected
  `LumaView2.app` top-level bundle so direct in-app updates can validate and
  install it. Application code and version did not change.

### 简体中文

- 为更新提示和多窗口打开提示加入 macOS 26 原生液态玻璃效果；图片画布和设置内容继续保持不透明，避免影响照片色彩判断与表单可读性。
- 相邻玻璃提示由系统容器统一协调；实际按钮提供独立交互反馈，静态状态文字不会表现为可点击控件。
- macOS 12–25 保留原有材质、间距和窗口行为；最低系统仍为 macOS 12，未启用旧版界面兼容覆盖。
- 打包纠正：使用更新器预期的 `LumaView2.app` 顶层应用包重新封装发行 ZIP，使应用内直接更新可以正常校验并安装；应用代码和版本均未改变。

## LumaView2 1.1.10 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Add a 1–10 **Wheel sensitivity** setting for wheel-based image browsing.
  Level 5 preserves the previous behavior; lower levels require more wheel
  travel and wait longer between switches, while higher levels respond to
  smaller, faster movements.
- Add a **Zoom / hand buttons** choice. Keep the default of left zooms and
  right grabs, or switch to right zooms and left grabs.
- Holding and dragging the selected zoom button changes zoom around the
  pressed point. The other button becomes a hand that pans enlarged images in
  the pointer direction, shows a closed-hand cursor while dragging, respects
  canvas bounds, and restores the normal cursor on release.
- Keep left double-click Fit available in both button layouts. General
  settings can scroll when localized mouse controls need more vertical space.

### 简体中文

- 新增 1–10 级 **滚轮灵敏度**：5 级保持原有手感；低等级需要更多滚动并延长切换间隔，高等级对更小、更快的滚动做出响应。
- 新增 **放大与抓手按键** 选择：默认左键放大、右键抓手，也可切换为右键放大、左键抓手。
- 按住所选的放大键上下拖动可围绕按下位置缩放；另一个按键会变成抓手，按住拖动时图片跟随鼠标平移，拖动期间显示闭合手型光标，受画布边界约束，松手后恢复普通光标。
- 两种按键布局都保留左键双击适合窗口；本地化内容需要更多高度时，通用设置页可滚动。

## LumaView2 1.1.9 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Add optional mouse-wheel browsing: roll down for the next image and up for
  the previous image at both fit and enlarged zoom. Burst debouncing prevents
  one wheel detent from skipping several files.
- Add optional left-button drag zoom: hold the left mouse button, drag up to
  zoom in, and drag down to zoom out around the pressed image point within the
  shared zoom limits.
- Add a dedicated **Mouse controls** section under **Settings → General** with
  independent switches for both behaviors, localized in all seven supported
  languages. Existing trackpad gestures, double-click fit, and the opt-out
  behavior remain available.

### 简体中文

- 新增可选的鼠标滚轮翻图：在适合窗口和放大状态下，向下滚动查看下一张，向上滚动返回上一张；连续事件防抖可避免一格滚轮跳过多个文件。
- 新增可选的左键拖动缩放：按住鼠标左键向上拖动放大，向下拖动缩小，并以按下位置为锚点，遵守统一的缩放上下限。
- 在 **设置 → 通用** 中新增独立的 **鼠标操作** 板块，为两项行为分别提供开关，并补齐七种支持语言的界面文案；原有触控板手势、双击适合窗口和关闭后的回退行为均保留。

## LumaView2 1.1.8 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Fix updates getting stuck on “Restarting LumaView2…”: wait for the old
  process to exit, escalate to `TERM` and then `KILL` only when necessary, and
  refuse to replace the app while the old process is still alive.
- Keep the previous backup until the replacement has launched successfully;
  restore and reopen it if launch verification fails.
- Add an independent one-second exit fallback when `NSApp.terminate` is delayed
  by an attached update sheet.

### 简体中文

- 修复更新卡在“正在重启 LumaView2…”：等待旧进程退出，必要时依次发送 `TERM` 和 `KILL`，旧进程仍存活时不再替换应用。
- 新版本确认启动成功前保留旧备份；启动验证失败时自动恢复旧版本并重新打开。
- 更新面板导致 `NSApp.terminate` 延迟时，通过独立的 1 秒退出兜底结束旧进程。

## LumaView2 1.1.7 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Update the canvas status percentage continuously during trackpad pinch
  magnification while keeping the native pointer-anchored zoom responsive.
- Commit the final value on release, restore the previous percentage on
  cancellation, and keep the status visible throughout an active pinch.

### 简体中文

- 触控板捏合缩放期间持续刷新画布状态栏中的缩放百分比，同时保留以指针位置为锚点的原生缩放。
- 松手时提交最终缩放；取消手势时恢复原百分比；捏合过程中状态栏保持可见。

## LumaView2 1.1.6 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Stabilize the bottom canvas status capsule while switching images: its width
  now depends only on the window, and the filename absorbs text-length changes.
- Give folder position and zoom fixed cells and reserve the HDR toggle’s slot,
  so crossing between HDR and SDR photos no longer moves neighboring metadata.
- Show a compact ellipsis in the position cell while indexing instead of
  changing the capsule width with the localized progress sentence.

### 简体中文

- 切换图片时固定底部状态胶囊：宽度只随窗口大小变化，文件名区域吸收不同长度的变化。
- 为文件夹位置和缩放值分配固定单元格，并为 HDR 开关预留位置；在 HDR 与普通照片之间切换时，相邻信息不再左右移动。
- 扫描文件夹期间位置单元格显示简洁省略号，不再因本地化的进度句子长度改变状态栏布局。

## LumaView2 1.1.5 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Turn the bottom-bar HDR badge into a pure on/off switch: it is bright when
  the saved HDR preference is on and dim after clicking it off. The adjacent
  `SDR` text is removed.
- Announce switch state as On/Off for VoiceOver while retaining the same
  hardware-aware EDR fallback when a display cannot show HDR.

### 简体中文

- 下方状态栏 HDR 徽标改为纯开关：保存的 HDR 偏好开启时高亮，点击关闭后变暗；移除旁边的 `SDR` 文字。
- VoiceOver 会读出开关的“开／关”状态；显示器不支持 HDR 时仍按硬件能力降级显示。

## LumaView2 1.1.4 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Draw the bottom-bar HDR badge directly with SwiftUI text and border
  primitives. This removes the Command Line Tools package’s dependency on
  loading an uncompiled loose SVG and makes the clickable HDR control visibly
  present.

### 简体中文

- 状态栏 HDR 徽标改为直接使用 SwiftUI 文本与边框绘制，消除命令行发布包对未编译松散 SVG 资源的依赖，使可点击的 HDR 图标实际可见。

## LumaView2 1.1.3 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Fix GitHub Release decoding so the `assets` array is retained and inspected
  for direct-update eligibility. This is the root cause that kept 1.0.3 and
  earlier 1.1.x builds on the browser-download fallback even when GitHub
  returned a valid ZIP and digest.
- Keep the no-cache request, checksum-sidecar fallback and deferred-update
  retry introduced in 1.1.1–1.1.2.

### 简体中文

- 修复 GitHub Release 解码遗漏 `assets` 字段的问题，使更新器真正读取 ZIP、校验文件和摘要并进入直接更新。这是 1.0.3 及此前 1.1.x 即使收到有效资产也总退回浏览器下载的根因。
- 保留 1.1.1–1.1.2 的无缓存请求、`.sha256` 附件回退和降级结果重试。

## LumaView2 1.1.2 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Force update checks to bypass cached GitHub release responses. A manual
  recheck now observes assets and digest metadata that appeared after the
  previous check instead of keeping a version-only fallback for up to the
  HTTP cache lifetime.
- Apply the same no-cache policy to the official release-page fallback.

### 简体中文

- 更新检查强制绕过缓存的 GitHub Release 响应；手动重新检查会立即看到上次检查之后才上传的附件与摘要，不再在 HTTP 缓存期内保留“仅发现版本”的降级结果。
- 官方发布页的回退检查同样使用无缓存策略。

## LumaView2 1.1.1 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Make direct updates independent of GitHub’s optional asset `digest` field:
  when it is absent, the updater downloads and validates the release’s bounded
  `.sha256` sidecar before installing.
- Retry a deferred version-only update once when the user continues, so a
  release whose assets become available shortly after publication can install
  without waiting for the normal check cache to expire.

### 简体中文

- 直接更新不再强依赖 GitHub API 可选的资产 `digest` 字段；字段缺失时，改为下载并严格校验同版本的 `.sha256` 附件后再安装。
- 用户继续更新时，会重新解析一次曾因附件尚未就绪而降级的版本结果；附件随后可用时无需等待检查缓存过期即可直接安装。

## LumaView2 1.1.0 — 2027-01-01

Apple Silicon arm64 release, ad-hoc signed and not notarized by Apple.

### English

- Display gain-map HDR and system-supported native HDR photos with Metal EDR
  on macOS 15 or later, while keeping macOS 12 as the application minimum and
  preserving an explicit SDR fallback.
- Show a dedicated clickable HDR badge in the bottom status bar, persist the
  “Show HDR” preference, and report the photo’s HDR type and effective display
  mode in Image Information.

### 简体中文

- 在 macOS 15 或更高版本中，通过 Metal EDR 显示增益图 HDR 和系统支持的原生 HDR 照片；应用最低版本仍为 macOS 12，并保留明确的 SDR 降级路径。
- 下方状态栏新增专用、可点击的 HDR 图标，保存“显示 HDR”偏好，并在图像信息中说明照片的 HDR 类型与实际显示状态。

## LumaView2 1.0.3 — 2026-12-31

This is an unsigned Apple Silicon release of the fork. It is ad-hoc signed,
not notarized by Apple, and not an official LumaView release.

### English

- Add one-click direct updates: download the verified arm64 release archive,
  check GitHub's SHA-256 digest and app metadata/signature, then replace the
  app safely, relaunch, or roll back without damaging the installed copy.
- Show a dedicated progress panel and localized failure messages for download,
  integrity, package and installation-location problems.

### 简体中文

- 新增一键直接更新：下载已校验的 arm64 发行包，核对 GitHub SHA-256、应用元数据与签名后安全替换并重启；失败时回滚，不破坏现有 App。
- 新增独立更新进度面板，以及下载、完整性、安装包和目录权限问题的本地化错误提示。

## LumaView2 1.0.2 — 2026-12-31

This is an unsigned Apple Silicon release of the fork. It is ad-hoc signed,
not notarized by Apple, and not an official LumaView release.
[Download the Apple Silicon ZIP](https://github.com/emotionalKode/LumaView2/releases/download/v1.0.2/LumaView2-1.0.2-macOS-arm64-adhoc.zip).

### English

- Replace the About window's Copy Version action with Check for Updates using
  the existing GitHub Release checker.
- Update the About window tagline to “Simple, fluid image viewing on your Mac.”
- Enable GitHub Issues on the Fork and restore the Report an Issue destination.
- Replace the app icon and in-app Luma logo with the Fork's black-cat pixel artwork.
- Optimize the three icon PNG resources to a 128-color palette while retaining
  non-transparent pixels and near-lossless visual fidelity.

### 简体中文

- 将关于窗口的“复制版本”按钮替换为复用现有 GitHub Release 检查逻辑的“检查更新…”。
- 关于窗口简介改为“在 Mac 上简单流畅地看图。”。
- 启用 Fork 的 GitHub Issues，恢复“报告问题”链接。
- 将 App 图标与应用内 Luma Logo 替换为 Fork 的黑猫像素风图标。
- 将三份图标 PNG 优化为不透明 128 色调色板版本，在保持接近无损观感的同时显著减小包体。

## LumaView2 1.0.1 — 2026-12-31

This is an unsigned Apple Silicon release of the fork. It is ad-hoc signed,
not notarized by Apple, and not an official LumaView release.
[Download the Apple Silicon ZIP](https://github.com/emotionalKode/LumaView2/releases/download/v1.0.1/LumaView2-1.0.1-macOS-arm64-adhoc.zip).

- Add pointer-anchored pinch zoom, zoomed two-finger panning, configurable pan
  direction and configurable horizontal/vertical swipe navigation.
- Add a 20% configurable canvas buffer, unified adjustable window sizing, and
  centered first/last-image feedback.
- Add a 150 ms crossfade image transition with a disable option and Reduce
  Motion support.
- Add an About tab in Settings with the project origin, independent fork
  boundary, author and AI-assistance disclosure, and links to the Fork,
  upstream project, original author, and MIT License.
- Quit after the final open window closes so no background-only Dock icon remains.
- Publish under the independent `LumaView2` identity and Fork update links.

这是本 Fork 的未公证 Apple Silicon 发行版，采用 ad-hoc 签名，不是官方 LumaView 正式版本。
新增鼠标锚定捏合缩放、放大后双指平移、可配置切图方向与轴向、20% 可配置画布
缓冲、统一可调窗口、居中首尾提示以及 150ms 淡入淡出切换动画。设置中新增“关于”
分页，用产品口吻说明项目来龙去脉、独立衍生的非官方边界、作者与 AI 协助披露，
并提供 Fork、上游、原作者及 MIT License 链接。
关闭最后一个剩余窗口后应用自动退出，Dock 图标同步消失。

## 2.0.1 — 2026-12-29

### English

- Fixed oversized Image Information popovers and clipped translations, especially on Intel Macs. Long metadata can now be scrolled on small screens.
- Position Image Information below the toolbar instead of covering the information button.
- Restore Command-Q and route viewer keyboard shortcuts through the owning AppKit window, including Command-= for zooming in.
- Keep Image Information open while a folder finishes indexing, and show bundled preview dimensions for Sketch documents.
- Handle invalid update responses without incorrectly reporting that the app is up to date.
- Reject files with a PDF extension but no PDF header before opening them in Core Graphics, preventing a potential crash.

### 简体中文

- 修复 Intel Mac 等环境下图片信息浮窗尺寸异常和多语言文字被遮挡的问题。小屏幕上可滚动查看较长的图片信息。
- 调整图片信息浮窗的位置，从工具栏下方弹出，避免遮挡信息按钮。
- 修复 ⌘Q 无法退出，并统一看图快捷键的原生窗口路由；⌘= 也可用于放大。
- 修复目录索引完成时图片信息可能被误关闭的问题，并显示 Sketch 文档内嵌预览的尺寸。
- 修复异常更新响应被误判为当前版本已是最新版的问题。
- 打开 PDF 前检查文件头，避免非 PDF 内容被错误识别后触发系统解码崩溃。

### 日本語

- Intel Mac などで画像情報ポップオーバーが大きくなりすぎたり、翻訳された文字が隠れたりする問題を修正しました。小さな画面でも長い画像情報をスクロールできます。
- 画像情報ポップオーバーをツールバーの下に表示し、情報ボタンを覆わないように修正しました。
- ⌘Q で終了できるように修正し、画像操作のショートカットを AppKit ウインドウ経由に統一しました。⌘= でも拡大できます。
- フォルダの索引作成中も画像情報を維持し、Sketch 書類の内蔵プレビューのサイズを表示するように修正しました。
- 更新情報が不正な場合に最新版と誤って表示する問題を修正しました。
- PDF の拡張子を持つファイルのヘッダーを確認し、PDF 以外の内容によるシステムのデコード時のクラッシュを防ぎます。

## 2.0.0 — 2026-12-28

### English

- First release signed with Developer ID and notarized by Apple, with a simpler first-launch experience on macOS.
- The notarized Intel installer and SHA-256 checksum are available. The Apple Silicon installer is undergoing Apple notarization.

### 简体中文

- 首个采用 Developer ID 签名并通过 Apple 公证的正式版本，简化 macOS 首次安装与启动体验。
- Intel 正式签名公证版和 SHA-256 校验文件已发布，Apple Silicon 安装包公证中。

### 日本語

- Developer ID 署名と Apple の公証に対応した初の正式版です。macOS で初回起動しやすくなりました。
- Intel 版の公証済みインストーラと SHA-256 チェックサムを公開しました。Apple Silicon 版は公証処理中です。

## 1.3.13 — 2026-12-22

### English

- Browsing photos is smoother. The next image and window size update together, fixing white flashes and a second resize.

### 简体中文

- 连续切图更顺滑。新图与窗口尺寸同步更新，修复闪白和二次跳动。

### 日本語

- 画像をすばやく切り替える際の白いちらつきと、ウインドウサイズの二段階の変化を修正しました。

## 1.3.12 — 2026-12-19

### English

- New About window showing the app icon, version and build number, with links to the website, source code, issue tracker and developer, offline copies of the LumaView and Tabler Icons license texts, and a Copy Version button.

### 简体中文

- 全新「关于」窗口：显示应用图标、版本与构建号，提供官网、源码、问题反馈与开发者链接，可离线查看 LumaView 与 Tabler Icons 许可全文，并支持复制版本信息。

### 日本語

- 「LumaView について」ウインドウを刷新しました。アプリアイコン、バージョンとビルド番号を表示し、公式サイト・ソースコード・問題報告・開発者へのリンク、LumaView と Tabler Icons のライセンス全文を同梱してオフラインで確認できます。バージョン情報をコピーすることもできます。

## 1.3.11 — 2026-12-12

### English

- Keep rotation controls accessible in narrow windows.
- Include license notices in both Mac installers.

### 简体中文

- 修复窄窗口中旋转按钮难以操作的问题。
- 两种 Mac 安装包均附带许可说明。

### 日本語

- 幅の狭いウインドウでも回転操作を使いやすくしました。
- 両方の Mac インストーラにライセンス情報を同梱しました。

## 1.3.10 — 2026-12-10

### English

- Image Information (⌘I) can display shutter counts for supported Canon CR3 and Sony ARW originals.
- Resize image windows freely and see sharper zoomed detail in long PNG and JPEG images.

### 简体中文

- 图片信息（⌘I）支持查看部分佳能 CR3 和索尼 ARW 原片的快门次数。
- 图片窗口可自由调整宽高，长幅 PNG 和 JPEG 放大后更清晰。

### 日本語

- 画像情報（⌘I）で、対応するキヤノン CR3 とソニー ARW の撮影原本のシャッター回数を表示できます。
- 画像ウインドウの幅と高さを自由に変更でき、縦長や横長の PNG・JPEG を拡大したときも鮮明に表示できます。

## 1.3.8 — 2026-12-08

### English

- Image Information (⌘I) shows the shutter count when recorded in a Nikon photo.

### 简体中文

- 图片信息（⌘I）可查看尼康照片中记录的快门次数。

### 日本語

- 画像情報（⌘I）で、ニコンの写真に記録されたシャッター回数を確認できます。

## 1.3.7 — 2026-12-07

### English

- Open large groups of files in batches, with a notice while new windows are opening. File checks run in the background.
- Prepare the next image or PDF page in your browsing direction when resources allow. LumaView can share ongoing renders for the same image or page at the same size and frees cached images under memory pressure.
- Decode animated GIF and WebP frames in the background. Show a still frame when macOS Reduce Motion is enabled.
- Before moving a file to Trash, LumaView checks whether it changed after the preview loaded. If it changed, LumaView refreshes the preview for review.

### 简体中文

- 批量打开大量文件时分批创建窗口，并显示开启提示。文件检查在后台进行。
- 资源允许时，沿浏览方向预先准备下一张图片或下一页 PDF。同一图片或 PDF 页在相同尺寸下可共用正在进行的渲染，内存紧张时会释放图片缓存。
- 在后台解码 GIF 和动态 WebP。开启 macOS「减弱动态效果」时显示静态画面。
- 移到废纸篓前，LumaView 会检查文件在预览加载后是否发生变化。如果文件已变化，会先刷新预览供你确认。

### 日本語

- 多数のファイルを開くときは、ウインドウを順次開いて進行中の案内を表示します。ファイルの確認はバックグラウンドで行います。
- リソースに余裕があるときは、閲覧方向に沿って次の画像や PDF ページを先読みします。同じ画像やページを同じサイズで描画する処理を共有し、メモリが不足すると画像キャッシュを解放します。
- アニメーション GIF と WebP をバックグラウンドでデコードします。macOS の「視差効果を減らす」が有効な場合は静止画を表示します。
- ゴミ箱に移動する前に、プレビューの読み込み後にファイルが変更されていないか確認します。変更があれば、確認できるようにプレビューを更新します。

## 1.3.6 — 2026-12-02

### English

- Open files or folders with `⌘O` and browse large folders faster.
- View image information with `⌘I` and jump directly to a PDF page.
- View new releases while keeping your windows open.
- Follow the system language or open the localized website from About.

### 简体中文

- `⌘O` 可打开文件或文件夹，大文件夹翻图更快。
- `⌘I` 查看图片信息，PDF 可直接跳到指定页。
- 查看新版本时保留正在浏览的窗口。
- 界面可跟随系统语言，「关于」可打开对应语言的官网。

### 日本語

- `⌘O` でファイルやフォルダを開けます。画像が多いフォルダの表示を高速化しました。
- `⌘I` で画像情報を表示し、PDF は指定のページへ移動できます。
- ウインドウを開いたまま新バージョンの情報を確認できます。
- システムの言語設定に従い、「このアプリについて」から対応言語の公式サイトを開けます。

## 1.3.5 — 2026-11-20

### English

- Open the download page and quit for easier upgrades; installer reminders in seven languages.
- Add a 0.8-second interval between deletions to prevent accidental rapid removal.

### 中文

- 新增“前往下载并退出”，安装包补充七语言升级提示。
- 连续删除间隔 0.8 秒，减少误删。

### 日本語

- ダウンロードページを開いて終了する更新操作と、インストーラの7言語の案内を追加。
- 誤操作を防ぐため、削除の間隔を0.8秒に設定。

## 1.3.4 — 2026-11-20

### English

- Press Delete to move the current file to Trash, with confirmation on first use.

### 中文

- 按 Delete 将当前文件移到废纸篓，首次使用会提示。

### 日本語

- Delete キーで現在のファイルをゴミ箱に移動。初回は確認を表示します。

## 1.3.3 — 2026-11-18

### English

- Improved update checks when the GitHub API is unavailable.

### 中文

- 改善 GitHub API 不可用时的更新检查。

### 日本語

- GitHub API を利用できない場合のアップデート確認を改善しました。

## 1.3.2 — 2026-11-18

### English

- Play animated GIF and WebP images.

### 中文

- 支持播放 GIF 和动态 WebP 图片。

### 日本語

- GIF とアニメーション WebP の再生に対応しました。

## 1.3.1 — 2026-11-07

### English

- Separate, smaller installers for Apple Silicon and Intel Macs.
- More reliable browsing, including reopening edited files and keeping full-screen images visible while sharing a window.
- Fit printed images to the printable area without unnecessary margins, while preserving the full image and its rotation.

### 中文

- Apple Silicon 与 Intel 分别提供更小的安装包。
- 改善图片浏览稳定性，修复重开已编辑图片及全屏共享时画布消失的问题。
- 打印按可打印区域适配，去除多余留白，保留完整图片与旋转方向。

### 日本語

- Apple Silicon と Intel 向けに、より小さなインストーラを個別に用意しました。
- 画像表示の安定性を改善し、編集済み画像の再表示と、ウインドウ共有中にフルスクリーンの画像が消える問題を修正しました。
- 画像全体と回転方向を保ちながら印刷可能領域に合わせ、余分な余白をなくしました。

## 1.3.0 — 2026-10-26

### English

- Keep zoom and rotation when turning PDF pages; automatically fade the information overlay while reading.
- Print images and PDF pages in their displayed rotation, and open multiple dropped files in separate windows.
- Clarify preview failures and default-app copies, and show progress and results for manual update checks.

- Lower the minimum system version to macOS 12 Monterey, with a universal build for Intel and Apple Silicon.
- Browse multi-page PDFs with page controls, ↑ / ↓ or Page Up / Page Down. The window follows each page's proportions; Image Information and printing use the current page.
- Return to the last-read PDF page after switching files in the same window.
- Redesign Settings with native General and Default Applications tabs. Choose common image formats or PDF to open with LumaView by default.
- Fix PDF Up / Down navigation on Monterey by handling page keys in the document window.
- Add French, Russian, Spanish, and Korean. English appears first in both language selectors; existing language preferences are preserved.
- Replace both rotation icons with clearer directional arrows from Tabler Icons.
- Keep native menu translations and the full-screen shortcut working after menu updates.
- Update existing error messages when the language changes, and avoid showing a preview failure while a window is paused in the background.
- Refit the window when reopening an edited image at the same path, and size PDF previews to their page proportions.
- Correct fractional-second exposure values in Image Information and resume automatic update checks after a system clock rollback.

### 中文

- PDF 翻页保留缩放和旋转；阅读时底部信息自动淡出，也可保持显示。
- 打印采用当前旋转方向，批量拖入图片可分别打开窗口。
- 明确预览失败原因和默认应用副本，手动检查更新增加进度与结果反馈。

- 最低系统降至 macOS 12 Monterey，继续提供 Intel 与 Apple Silicon 通用版。
- 支持多页 PDF，通过页码控件、↑ / ↓ 或 Page Up / Page Down 翻页。窗口适应各页比例，信息面板显示当前页信息，并可打印当前页。
- 在同一窗口切换文件后返回 PDF，继续阅读上次的页码。
- 设置窗口改为原生“通用”和“默认应用”分页，可按常见图片格式或 PDF 设置默认打开方式。
- 修复 Monterey 上 PDF 上下键翻页不生效的问题，由文档窗口直接处理页面按键。
- 新增法语、俄语、西班牙语和韩语；菜单与设置中的 English 均置于首位，保留已有语言偏好。
- 更换一对方向更清晰的 Tabler 旋转图标。
- 修复菜单刷新后原生菜单译文丢失、全屏快捷键失效的问题。
- 切换语言时同步更新已有错误提示；后台暂停画布时不再误显示预览失败。
- 同路径图片编辑后重新打开时，窗口适配新尺寸；PDF 预览按页面比例显示。
- 修正图片信息中的小数秒曝光值，以及系统时间回拨后自动更新检查不运行的问题。

### 日本語

- PDF のページを切り替えても拡大率と回転を保持します。閲覧中は情報表示が自動的に消え、常時表示も選べます。
- 表示中の向きでプリントでき、複数のファイルをドロップすると個別のウインドウで開きます。
- プレビューできない理由や別のアプリのコピーを明示し、アップデート確認の進行状況と結果を表示します。

- 対応する最小 OS を macOS 12 Monterey に変更しました。Intel と Apple Silicon に対応するユニバーサルビルドを提供します。
- 複数ページの PDF に対応しました。ページ操作ボタン、↑ / ↓、Page Up / Page Down で移動でき、ウインドウは各ページの縦横比に合わせて調整されます。情報表示とプリントも現在のページに対応します。
- 同じウインドウで別のファイルに切り替えてから PDF に戻ると、最後に開いていたページから読み続けられます。
- 設定をネイティブの「一般」と「デフォルトのアプリ」タブに整理しました。一般的な画像形式や PDF を LumaView で開くよう設定できます。
- Monterey で PDF の上下矢印キーが効かない問題を修正し、書類ウインドウでページ操作キーを直接処理するようにしました。
- フランス語、ロシア語、スペイン語、韓国語を追加。言語メニューと設定では English を先頭に表示し、選択済みの言語は維持します。
- 回転方向が分かりやすい Tabler Icons のアイコンに変更しました。
- メニュー更新後に翻訳が元に戻る問題と、フルスクリーンのショートカットが使えなくなる問題を修正しました。
- 言語を変更すると表示中のエラーメッセージも切り替わります。バックグラウンドで画像表示を一時停止している間に、プレビュー失敗と表示される問題を修正しました。
- 同じパスの画像を編集後に開き直すと、新しいサイズに合わせてウインドウを調整します。PDF プレビューもページの縦横比に合わせて表示します。
- 画像情報の小数秒の露光時間を正しく表示し、システム時刻を戻した後も自動更新チェックが再開するよう修正しました。

## 1.2.9 — 2026-10-25

### English

- Keep the image visible during full-screen transitions and refit the window to its current rotation when leaving full screen.
- Fix stale Image Information results while browsing and improve access from the toolbar overflow menu.
- Keep explicitly opened hidden images selected and report folder access errors without closing the current image. Restore ⌘O after the last window closes.
- Tighten image-cache accounting and cancel unnecessary prefetching. Bound Sketch preview extraction by output size and time.

### 中文

- 修复全屏切换时画面被清空的问题，退出全屏后按当前旋转方向适配窗口。
- 修复切图后图片信息可能显示旧结果的问题，完善折叠工具栏中的信息按钮。
- 正确保留主动打开的隐藏图片；目录无法读取时显示原因并保留当前图片。关闭最后一个窗口后仍可用 ⌘O 打开文件。
- 优化图片缓存计费和预读取消，为 Sketch 预览解压设置大小与时间上限。

### 日本語

- フルスクリーンへの切り替え中に画像が消える問題を修正。フルスクリーンを終了すると、現在の回転方向に合わせてウインドウを調整します。
- 画像を切り替えた後に「画像情報」に古い結果が表示される問題を修正し、ツールバーの隠れた項目からも開けるよう改善しました。
- 直接開いた隠し画像の選択を維持し、フォルダを読み取れない場合も現在の画像を表示したままエラーを知らせます。最後のウインドウを閉じた後も ⌘O でファイルを開けます。
- 画像キャッシュの使用量計算と不要な先読みのキャンセルを改善。Sketch プレビューの展開に出力サイズと時間の上限を設けました。

## 1.2.8 — 2026-10-17

### English

- Show square and portrait images edge to edge, without blank strips beside the canvas.
- Fix a launch-time crash that could occur before macOS finished creating the application object.

### 中文

- 正方形和竖图贴合窗口两侧，不再留下白边。
- 修复 macOS 尚未完成应用初始化时可能发生的启动崩溃。

### 日本語

- 正方形や縦長の画像を左右の余白なく表示します。
- macOS がアプリケーションの初期化を終える前に発生することがあった起動時のクラッシュを修正しました。

## 1.2.7 — 2026-10-17

### English

- Match the window to the image canvas below the toolbar, removing the blank strips beside square and portrait images.

### 中文

- 窗口按工具栏下方的实际画布尺寸适配图片，去除正方形与竖图两侧的留白。

### 日本語

- ツールバー下の画像表示領域にウインドウを合わせ、正方形や縦長の画像の左右にできる余白をなくしました。

## 1.2.6 — 2026-10-17

### English

- Close Image Information when moving to another image, so EXIF never remains from the previous file.
- Resize the canvas and window after rotation, keeping the full image fitted to its new orientation.

### 中文

- 切换图片时自动关闭“图片信息”，避免保留上一张图片的 EXIF。
- 图片旋转后，画布与窗口会按新的方向调整，完整贴合画面。

### 日本語

- 前後の画像へ移動すると「画像情報」を閉じ、前の画像の EXIF が残らないようにしました。
- 画像を回転した後、キャンバスとウインドウが新しい向きに合わせて調整され、画像全体をぴったり表示します。

## 1.2.5 — 2026-10-17

### English

- Corrected the portable SHA-256 file shipped with the universal DMG so downloads can be verified directly.

### 中文

- 修正通用 DMG 附带的可移植 SHA-256 校验文件，下载后可直接校验。

### 日本語

- ユニバーサル DMG に添付するポータブルな SHA-256 チェックサムファイルを修正し、ダウンロード後に直接検証できるようにしました。

## 1.2.4 — 2026-10-17

### English

- Added an on-demand Image Information inspector for file facts and embedded EXIF data.
- Made each image window recalculate its canvas geometry when browsing so the full image stays visible without side rails.

### 中文

- 新增按需读取的“图片信息”面板，可查看文件信息与内嵌 EXIF 数据。
- 浏览上一张、下一张时，窗口会按当前图片重新计算画布尺寸，完整显示画面且不再留下左右留白。

### 日本語

- ファイル情報と埋め込み EXIF を必要なときだけ確認できる「画像情報」パネルを追加しました。
- 前後の画像へ移動したときにウインドウがキャンバスの寸法を再計算し、画像全体を表示して左右の余白を残さないようにしました。

## 1.2.3 — 2026-10-16

### English

- Added complete Japanese localization for the app, website, README, QA guidance, and release documentation.

### 中文

- 为应用、官网、README、QA 指引和发布文档补充完整日语本地化。

### 日本語

- アプリ、公式サイト、README、QA ガイド、リリース文書に日本語ローカライズを追加しました。

## 1.2.2 — 2026-10-15

- Added a universal macOS build with both Apple Silicon (`arm64`) and Intel (`x86_64`) slices.
- Updated build, packaging, mounted-DMG verification, installer, documentation, and release guidance to require and describe the universal artifact.

### 中文

- 新增同时支持 Apple Silicon（`arm64`）与 Intel（`x86_64`）的 macOS 通用版。
- 更新构建、打包、挂载后 DMG 校验、安装界面、文档与发布流程，统一要求并说明通用安装包。

### 日本語

- Apple Silicon（`arm64`）と Intel（`x86_64`）の両方に対応する macOS ユニバーサル版を追加しました。
- ビルド、パッケージ作成、DMG マウント後の検証、インストーラ画面、文書、リリース手順を更新し、ユニバーサルインストーラの要件と内容を統一しました。

## 1.2.1 — 2026-10-15

- Restored source-build compatibility with Xcode 15.4 by removing a Swift name-shadowing ambiguity in the canvas and explicitly selecting Darwin trigonometry for rotated bounds.
- Reworked Finder and window ownership: every selected file now receives one independent AppKit-owned document window, with no transient SwiftUI placeholder scene.
- Show the chosen image before its immediate folder is indexed; cancellation stops only the relevant window's scan or prefetch work.
- Replaced the shared decode cache with bounded global LRU caches, while each window owns and cancels only its own adjacent-image prefetch operations.
- Clear the prior render as soon as a new image is requested, preventing an old frame from appearing under a new file title.
- Bound Sketch preview extraction to a 64 MiB output limit and a four-second timeout, with cooperative cancellation of the archive process.
- Added a 1/4/8-window 5K synthetic baseline to the validation harness for RSS, first-image time, and navigation latency.
- Renamed the app-specific image-controls menu to Image / 图像 and preserved macOS Help instead of replacing it.
- Published the first Apple-silicon DMG through the documented transparent preview path, with a matching SHA-256 asset and non-notarized first-run guidance.

### English

- Added preview support for `.sketch` documents through the embedded page preview.
- Completed key-based English and Simplified Chinese localization with coverage tests.
- Added a native About panel plus a safe GitHub release checker with automatic, manual, available-update, and offline states.
- Rebuilt the DMG installer with original LumaView artwork, a clear drag-to-install flow, and reproducible Finder layout validation.
- Made standard macOS menu labels follow LumaView's selected language without replacing the system Help menu.
- Standardized the project with bilingual documentation, contributor, privacy, security, release, and CI records.

### 中文

- 通过读取文档内置页面预览，新增 `.sketch` 文件预览支持。
- 完成基于 key 的中英文资源库，并加入翻译完整性测试。
- 新增原生“关于”面板与安全的 GitHub 更新检查，涵盖自动检查、手动检查、有新版本和离线失败状态。
- 重制 DMG 安装界面：使用原创 LumaView 品牌插画、清晰拖拽引导，并加入可复现的 Finder 布局校验。
- 让 macOS 标准菜单完整跟随 LumaView 的语言选择，同时保留系统“帮助”菜单。
- 补齐双语文档、贡献、隐私、安全、发布和 CI 记录，使项目管理方式与同级项目一致。

### 日本語

- 埋め込みページプレビューを読み取り、`.sketch` 書類のプレビューに対応しました。
- key ベースの英語・簡体中国語リソースと、翻訳の完全性テストを整備しました。
- ネイティブの「LumaViewについて」パネルと安全な GitHub 更新確認を追加し、自動確認、手動確認、更新あり、オフライン失敗の状態を扱えるようにしました。
- オリジナルの LumaView ブランド画像、分かりやすいドラッグ＆ドロップ案内、再現可能な Finder レイアウト検証を備えた DMG インストーラを再構築しました。
- macOS の標準メニューを LumaView の選択言語に追従させつつ、システムの「ヘルプ」メニューを維持しました。
- 二言語の文書、コントリビューション、プライバシー、セキュリティ、リリース、CI の記録を整備し、同等プロジェクトと一貫した管理方式にしました。
