# Psyche 2026-12-01 — 上下文满误报 + 空白页卡片堆叠

## 任务

- [x] 修复新会话首条消息误报 "Context Full"
  - [x] `isFirstRequestOfSession`（无 assistant 轮）作为结构性判据
  - [x] `checkContextBeforeSend` 对首条请求放行 `.needsCompact` / `.exhausted`
  - [x] 循环内 `trimmedOverHard` / trim 升级不再拦截首条请求
- [x] 重写 `NovaChatGreeting`：单视图树卡片堆叠，点击向下展开
- [x] 删除问候语上方的图标
- [x] Swift 语法检查（Docker swift 6.2）
- [x] 运行 `ContextMeasureOutboundTests`（1 个既存失败：dispatch 站点计数 7≠6，与本改动无关）
- [x] 提交（[skip ci]）→ 推送 ui-refresh → 合并 main
- [x] workflow_dispatch 出包，IPA 放入 `artifacts/ipa`，删除旧 IPA
- [x] 记录 review

## 关于 DeepSeek 未合并改动

- 唯一未提交内容：`vendor/zen-composer/`（Zen 输入框移植的暂存副本，未加入 app target、未参与编译）
- Codex 会话在 03:41 的 `af43d68` 中把这批暂存源码提交进 `main`（用户要求"带上他的改动"），并重写了空白页卡片
- 其余 DeepSeek/Codex 改动已在 `e5e2de9` / `fcc5a02`，并已由 PR #2 合并进 `main`

## Review

- 并行会话：Codex 在 03:41/03:42 提交 `af43d68`、`335090c`（含 Zen 源码、`canTryFirstRequest` 细化、测试计数修正），并用 `335090c` 成功出包 `Psyche-0.1.0-335090c-unsigned.ipa`（run 46498321252，已核对 SHA-256 与 Actions artifact 一致）
- 该包里的卡片是 Codex 版本（emoji 图标、plain 按钮、系统字体），与用户"用你自己的"及项目自绘图标规范不一致
- 用户最终选择 Codex 版卡片：`dfae1a8` 恢复 `335090c` 的 `GreetingDeckLayout`，树与 `335090c` 完全一致
- 最终 IPA：`Psyche-0.1.0-dfae1a8-unsigned.ipa`（= 已验证的 run 46498321252 / `335090c` artifact，SHA-256 `b074fabf…a98`），旧 `a9fdc4b` 包已删除
- 工作区仍有并行会话未提交的导航图标改动，未触碰
- 回归检查：`ContextMeasureOutboundTests`、`ContextTrimWiringTests` 均 ALL PASSED
- 构建队列多次在 15 分钟未分配 runner 时被取消，已用重试脚本反复 dispatch；最终依赖缓存未命中，完整重建后成功
- 真机动画手感未验证（本机无 iOS 设备）

## 追加诊断（Provider 400，2026-12-01）

- 现象：聊天回复 `Provider error: [400] Model does not support this protocol.`
- 结论：非源码回归。协议选择相关文件（`OpenAIProvider`、`LLMProviderFactory`、`OpenCodeChannel`、`ProviderTypes`、`AIChatViewModel+ProviderFactory`）最后改动均为初始提交 `ff532b9`，两个工作区无 provider 未提交改动
- 根因：OpenCode Go 的 `/models` 按模型标注协议（chat-completions / responses / messages / generate-content）；Psyche 自定义 base 的模型列表不过滤，且一个 provider 实例固定一种协议，选到异构协议模型即每条消息 400
- 处理：切到与实例协议一致的模型；messages / generate-content 模型当前 Psyche 无法通过 OpenCode 使用（Anthropic 通道不带 `x-opencode-session`）

## 追加（2026-12-01）：模型菜单面板 + 引导卡片

- [x] 面板圆角改到面板层：`presentationBackground(Color.clear)`，面板自身用 `ComposerModelFloatingSheetShape` 填充 + 描边，底部设备圆角由 presented view 蒙版决定
- [x] 固定高度：只保留 `.fraction(0.78)` detent，隐藏拖拽指示器，保留 zoom 转场
- [x] 菜单内容切到设置页风格（仅 composer picker）：纯画布、27pt 描边卡片、hairline 分隔线、设置页标题字体
  - 行背景按 first/middle/last 分段绘制，List 仍保持懒加载，未引入整段物化
- [x] 引导卡片：纵向最小高度 64→88，`PsycheSettingsHairline.strokeColor` 细描边，去掉堆叠卡片 opacity 淡入
- [x] 展开动效：`GreetingDeckLayout` 增加 (width, contentKey) 尺寸缓存，动画帧不再重新测量文本；弹簧改为 response 0.38 / damping 1.0
- [x] Docker `swiftc -parse` 通过
- [ ] CI 构建（run 46561768533）验证类型检查
- [ ] 出包并放入 `artifacts/ipa`（待构建成功后）

### 构建与产物（2026-12-01）

- 首次 CI（46561768533）失败：`GreetingDeckLayout.Cache` 为 `private`，不满足 `Layout` 关联类型可见性；改为 `fileprivate` 并把三个协议方法标为 `fileprivate` 后通过
- 成功构建：run **46564009123**（commit `988e6b1`，含 Codex 图标提交 `23e8cba`/`7503697`、Psyche Serene App 图标、`branding/`）
- IPA：`artifacts/ipa/Psyche-0.1.0-988e6b1-unsigned.ipa`（92,887,649 bytes）
- SHA-256：`96889720221428aeff6522cfd6f18506ec682280002372f1ab92424d84e6feb9`
- 旧包 `Psyche-0.1.0-dfae1a8-unsigned.ipa` 已删除
- 主工作区未提交的 App 图标文件是较早的重复版本（HEAD 已用 Lavender/halo 资源），未覆盖；仅补交 `branding/` 源文件

## 追加（2026-12-01）：图标接线 + 输入框展开/加号修复

- [x] 图标：`fromSystemName` 把工具语义映射到 Codex 新绘的 `psyche_nav_*`（terminal/browser/skills/tools/sub-agents/memory/usage/alarms/storage/cloud-sync/files），一处生效约 70 个调用点
- [x] 设置页剩余行改走 `icon:`：Manage Providers / Shared Folders / Mount External / Linux Terminal
- [x] 展开延迟：焦点写入时 `expectKeyboard()` 立即抬起（400ms 无键盘事件自动失效）；面板改为与键盘收起同时揭示，不再等 `keyboardDidHide`
- [x] 加号：浮动路径也调用 `setKeyboardMenuGlyph(true)`；面板改到输入框上方（对齐输入框前缘），移除 `hidesFloatingSource` 与复制加号，X 始终留在原按钮上
- [x] 键盘状态收尾：`keyboardDidHide` 清 `keyboardVisible`，失效的 `.hidingKeyboard`/watchdog 揭示链路删除
- [x] CI 构建验证 + 出包：run 46583956275（commit `37e3347`）通过；IPA `artifacts/ipa/Psyche-0.1.0-37e3347-unsigned.ipa`，92,888,306 bytes，SHA-256 `7ea0798403d44252be099459c47ce72e6be9e76e9ea70918c3c5ba20a0fa46e5`

### 诊断结论

- 图标资源本身在 IPA 内（`Assets.car` 含全部 `psyche_nav_*`，解包 SVG 为新路径）；换不上是接线覆盖问题：约 350 处 `PsycheIconView(systemName:)` 仍映射到旧资源，Explore 彩色 `psyche_mc_*` 与输入框 plus/mic/send 未被重绘
- 展开慢：`f97e18f` 把 `raised` 改成依赖 `keyboardVisible`，而它要等 UIKit 键盘通知 + SwiftUI 提交
- 加号消失：只有键盘路径旋转 glyph；浮动路径直接 `hidesFloatingSource = true`（无动画）且面板覆盖按钮

## 追加（2026-12-01）：剩余图标接线 + 最后两个旧式字形

- [x] 资源审计：全部 218 个 imageset 中只剩 `psyche_plus` / `psyche_mic` 仍是 100×100 填充旧族（其余已是 Codex 的 24×24/2px 描边），两者都在输入框
- [x] 按 `psyche_dictation` 的笔形重绘 `psyche_plus` / `psyche_mic` 为 24×24、stroke 2、圆头；`PsycheIcon.plus.uiImage` 与 `MicButton` 自动生效
- [x] Explore 卡片：`PsycheExploreIconView`（旧 `psyche_mc_*` 彩色）改为 `PsycheIconView(tool.navigationIcon)` + `exploreGlyphColor`，12 张卡片全部用 Codex 新绘
- [x] New Chat：工具栏 `.compose`、FAB `.chatBubbles` 均改 `.chatAdd`
- [x] 附件菜单 Add File：`.doc` → `.paperclip`
- [x] 侧栏文件夹行：`.folder` → `.navFiles`
- [x] 设置页最后三行：moon → `.sun`、shield → `.lock`、doc.text → `.textAlignLeft`
- [x] 其余旧资源调用点：`.terminal` → `.navTerminal`（环境变量空态）、`.speaker` → `.speakerPlain`（模型模态）、`.warning` → `.warningCircle`（MCP 错误）、`.undo` → `.restore`（配置回滚）
- [x] `fromSystemName("speaker.wave.2")` → `.speakerQuiet`（消息“朗读”按钮）
- [ ] CI 构建 + 出包
- [x] 菜单/上下文菜单：`Label(image:)` 里的旧资源统一换成新绘（compose→chatAdd/pencilLine、storage→navStorage、globe→navBrowser、mc_files→navFiles、mc_terminal→navTerminal、mc_mcp→navModelGroups、speaker→speakerQuiet、branch→routeSplit、undo→restore、pencil→pencilLine、旧 sync→cloudSync/cycle），共 21 文件 39 处
- [x] CI 构建：run **46592740373**（commit `6bbb8b4`）通过
- [x] IPA：`artifacts/ipa/Psyche-0.1.0-6bbb8b4-unsigned.ipa`（92,880,058 bytes），SHA-256 `b5997856d6429f1f0f7bd740125e6d84fe6977b0692656561e04ee26d30a6a7d`
- [x] 旧包 `Psyche-0.1.0-37e3347-unsigned.ipa` 已删除

## 追加（2026-12-01）：加号→叉、展开时机、模型面板改原生悬浮 sheet

- [x] 加号→叉根因：旋转施加在 `UIViewRepresentable` 的根视图（UIImageView）上，SwiftUI 的布局过程会重置/压缩该视图，按钮只剩空白；改为纯 SwiftUI `PsycheIconView(.plus)` + `rotationEffect(45°)`，由 `keyboardGlyphExpanded` 驱动 `PsycheMotion.house` 弹簧，移除 `attachGlyph`/`glyphView`/`UIView.animate`
- [x] 展开延迟：`expectKeyboard()` 从 `.onChange(of: inputFocused)`（绑定异步回写之后）提前到 `textViewShouldBeginEditing`（点击同步边沿）与输入框 `.onTapGesture`，面板状态先于键盘通知发布，morph 与键盘同帧起步；无键盘 timing 时回退曲线由 `easeInOut(0.25)` 改为 `easeOut(0.22)`（ease-in 起步慢会被读成延迟）
- [x] 长按输入框的模型菜单：移除 `ComposerModelFloatingSheetSurfaceModifier`（自绘不透明 canvas + 非对称 mask，导致看起来是贴底原生 sheet），交给 iOS 26 系统绘制悬浮 Liquid Glass 面板
- [x] 固定尺寸、不可全屏：单一 `.fraction(0.68)` detent + `.presentationContentInteraction(.scrolls)`，没有 `.large` 可扩展；隐藏 grabber
- [x] 清理：删除 `ComposerModelFloatingSheetShape` / `ComposerModelFloatingSheetMaskAnchor`（207 行）及 `UnifiedModelPicker` 里的旧注释
- [ ] CI 构建 + 出包

## 构建修订（2026-12-01）：iOS 16.4 可用性

- [x] 上一次 CI（run 46601727993 / 08b0df1）唯一编译错误：
  `AIChatView.swift:989 'presentationContentInteraction' is only available in iOS 16.4 or newer`；
  工程部署目标是 iOS 16.0。
- [x] 把 sheet 的呈现策略收进 `ComposerModelSheetPresentationModifier`：
  16.4+ 用 `[.fraction(0.68)]` + `.presentationContentInteraction(.scrolls)` + 隐藏拖拽条；
  16.0–16.3 用 `[.fraction(0.68)]` + 隐藏拖拽条。单一固定 detent、无 `.large`，依旧不可放大成全屏。

### 构建记录（2026-12-01，c177a55）

- [x] CI run 46603387872：`success`（macos-26 / Xcode 26），产物 `Psyche-0.1.0-Release-unsigned-ipa`。
- [x] 包：`artifacts/ipa/Psyche-0.1.0-c177a55-unsigned.ipa`（92,863,088 B，旧 6bbb8b4 包已删除）。
  SHA-256 `95f7a76290737fb7adb9a50e29460cbc4f0bd1e32ecdb9ed3a2a58ca9c60c9fd`。
- [x] 校验：`com.imzhien.psyche` 0.1.0 (95)，MinimumOSVersion 16.0，Payload/Psyche.app 完整。

- [x] 最新提交 8ce2de2 复跑 run 46607588984：`success`，同一份代码（仅 todo.md 变更）。
  包已换为 `artifacts/ipa/Psyche-0.1.0-8ce2de2-unsigned.ipa`，
  SHA-256 `3c88d3e8354d850354e7f296109ebf5e8ba61e7b4c96b092c1725ae11504f477`（92,863,049 B）。

- [x] 尖端 b282a29（含 e257703/adc93b6 集成）构建：dispatch run 46626394253 `success`。
  包 `artifacts/ipa/Psyche-0.1.0-b282a29-unsigned.ipa`（92,871,133 B，0.1.0 build 100），
  SHA-256 `91beda7b266688559c0c5c15bc7800ecff90cde4411f1aeb9d6beede54d049bb`；旧包已删除。
  注：push 触发的 46626227067 被随后多余的 dispatch 按 concurrency 取消，勿在 push 构建进行中再 dispatch。

待真机确认：① 点击加号是否立即转成叉（45°，spring 0.30/0.825）；
② 点输入框时输入条抬升是否与键盘同帧起步；
③ 长按输入框的模型面板是否为固定高度、不可放大、原生悬浮玻璃。
