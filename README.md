<div align="center">

# MAGI Desktop

**让 ChatGPT 桌面端拥有 EVA-02 / MAGI 风格的红黑工业化界面。**

macOS · Apple Silicon · 非官方社区主题

[简体中文](#项目介绍) · [English](#english) · [更新日志 / Changelog](CHANGELOG.md) · [下载 / Releases](https://github.com/KakisHuendchen/MAGI-Desktop/releases)

</div>

> 当前为开发预览。维护者已公开发布本机测试 DMG（Pre-release），尚未完成独立 Mac 安装、安全及素材授权验收；不属于正式发行版。

## MAGI 1.1 · 源码预览

**[从 Alpha 2.3 升级到 1.1，逐项对照](desktop/UPGRADE-1.1.md)** · [查看源码和构建步骤](desktop/README.md) · [模拟测试](desktop/tests) · [更新日志](CHANGELOG.md)

本次重点是长对话和窗口缩放。仪表更新只改动自己的读数，窗口变窄时收起仪表并暂停对应采样。菜单栏可随时暂停和恢复主题。启动器支持 AppPorts 的实际应用路径，使用专用调试管道，不再注册登录项或监听固定端口。

| 常见问题 | 1.1 的变化 |
| --- | --- |
| 打开后要等十秒 | 取消强制开屏和自检，可选短暂淡入 |
| 聊得越久越卡 | 旧版刷新仪表可能重扫整页。现在只更新有变化的读数，繁忙时合并待发数据 |
| 仪表挡住正文 | 窄窗口自动收起仪表，无可见仪表时停止对应采样 |
| 关闭后还有后台任务 | 不新增登录项，取消媒体常驻重连。旧版已注册的服务需另行停用 |
| 升级后少了哪些功能 | 取消播放控制和网关延迟探测，媒体与音频默认关闭。菜单栏改为 15 项设置 |

**本机验证环境**为 Apple Silicon、macOS 26.5 和 ChatGPT 26.1218.51550（48034）。准备好 Xcode Command Line Tools 和 Node.js 26 后，在仓库根目录运行以下命令。

```bash
cd desktop
bash build.sh
open "build/MAGI 1.1.app"
```

在模拟页面中连续更新 40 次文字，记录主题调用 `getBoundingClientRect()` 的次数。以下是同一台 Mac 上一次测试的结果。

| 模拟消息块 | 旧版基础主题 | 1.1 本地测试版 |
| --- | ---: | ---: |
| 25 | 3,372 | 2 |
| 650 | 78,372 | 2 |

这些数字只反映主题读取元素位置的次数。整机速度和真实长会话的表现仍需进一步测试。公开源码使用几何 M 标志，第三方采样工具需自行提供。**下方截图、DMG 和 Homebrew 安装方式对应旧版 Alpha 2.3。** 1.1 暂仅提供源码。

## Alpha 2.3 快速下载

**当前公开测试版：v1.0.0-alpha.2.3**

[下载 Alpha 2.3 DMG](https://github.com/KakisHuendchen/MAGI-Desktop/releases/download/v1.0.0-alpha.2.3/MAGI-Desktop-v1.0.0-alpha.2.3-arm64.dmg) · [Release](https://github.com/KakisHuendchen/MAGI-Desktop/releases/tag/v1.0.0-alpha.2.3) · [更新日志](CHANGELOG.md)

```bash
brew install --cask KakisHuendchen/tap/magi-desktop
```

已安装旧版的用户可执行：

```bash
brew update
brew upgrade --cask magi-desktop
```

> 本版本未经 Apple 公证，独立 Mac 安装及完整功能验收尚未完成。


## 项目介绍

MAGI Desktop 是一个面向 macOS ChatGPT 桌面客户端的独立主题启动器。灵感来自《新世纪福音战士》中的 MAGI 超级计算机和 EVA-02，保留原客户端功能，通过运行时换肤重新设计界面，并加入真实的本机监控与媒体控制模块。

## Alpha 2.3 开屏动画 · V13

![V13 真实开屏动画](assets/boot.gif)

约十秒的 NERV 启动演出：标识纵轴旋转、MAGI 三核心依次点亮、扫描线与分段进度条。新版加入 LOGO 归位和 POST 仪表自检演出；原 GIF 保留用于展示最初的开屏设计。

## 实机展示 · Alpha 2.3

### 图一 / 侧边栏、图标与设置入口 · NAVIGATION

<p align="center"><img src="assets/magi-alpha23-sidebar.png" alt="Alpha 2.3 侧栏图标与设置入口" width="300"></p>

- **侧边栏：** 新聊天、项目和最近记录重新分区，左侧导航图标、选中状态、直角边框与工业警戒条纹统一采用 NERV 视觉语言。
- **图标及图表：** 导航图标、按钮及图表容器、配色与边框纳入全局主题，保留原有数据及交互。本图主要展示侧栏图标，具体数据图表未在这一帧出现。
- **设置入口：** 图一底部的 `MAGI / CONFIG` 是备用设置按钮；图二右侧绿色「電力充足」仪表同样可以点击打开原生 MAGI Settings。17 项模块可独立配置，保存后完全退出 ChatGPT 并重新启动生效。

### 图二 / 新聊天 · MAGI 实时控制台 · CENTRAL DOGMA

![Alpha 2.3 新聊天实机界面](assets/magi-alpha23-dashboard.png)

新版首页不只是 EVA 风格的装饰：NERV 标识、低对比度 EVA-02 水印、几何背景、输入框和状态区统一成 MAGI 控制台，并加入实际运行的系统组件。

| 模块 | 实际功能 |
| --- | --- |
| MELCHIOR-1 / BALTHASAR-2 / CASPER-3 | 由 macmon 读取本机 CPU、内存、GPU 监控数据，并实时更新 |
| 通信雷达 | 测量本地网关往返延迟，展示本机网络收发速率；并非 ChatGPT 服务器延迟 |
| 数字时钟 | 显示本机时间与日期 |
| 媒体控制 | 读取系统正在播放的媒体信息、封面、进度，并支持上一曲、播放/暂停、下一曲 |
| 音频示波器 | 采集系统音频，在内存中分析音量和波形；无音频时显示无信号 |
| 系统状态区 | 结合可用的本机状态数据展示运行情况 |
| 電力充足 | **点击绿色仪表打开设置**，支持六页原生配置面板及 17 项模块开关 |

POST 自检、扫描线、雷达视觉动效和 NERV 装饰文字属于主题演出，并不代表计算机安全检测或真实作战系统。媒体与音频采集受 macOS 权限及兼容性限制。

### 图三 / 聊天界面 · 元素优化 · TERMINAL

![Alpha 2.3 聊天界面实机截图](assets/magi-alpha23-conversation.png)

- **消息与排版：** 用户消息独立红黑容器，回答区保留清晰的标题和正文层级。
- **代码与交互：** 统一代码块标题栏、语言标识、语法高亮、复制及运行按钮；卡片和图表延续全局主题。
- **背景与细节：** 低对比度六边形纹样、EVA-02 水印、边缘刻度、右侧三贤人装饰、滚动条及底部输入框统一视觉，尽量不影响阅读和原有功能。

该图使用专门创建的界面测试对话，不是实际私人聊天。

## 版本演进 · 与此前测试版对比

以下保留早期实机截图，专门用于展示本次更新前后的差异，并非 Alpha 2.3 的截图。

| 此前测试版 · 新聊天首页 | Alpha 2.3 · 实时控制台 |
| --- | --- |
| ![早期新聊天首页](assets/home.png) | ![Alpha 2.3 新聊天首页](assets/magi-alpha23-dashboard.png) |

此前首页以标识、三核心装饰和输入框为主；Alpha 2.3 增加真实硬件监控、时钟、媒体控制、音频波形、网络雷达、系统状态区、背景与模块设置。

<details>
<summary>查看早期侧边栏及图表主题实机截图</summary>

![早期对话与图表主题](assets/conversation.png)

早期开发截图，聊天标题、项目名称和对话文字已遮挡。图表细节经过匿名化处理。

</details>

## 历史更新 · v1.0.0-alpha.2.3

- 真实硬件监控与网络、媒体、音频仪表。
- 17 项模块配置及六页原生 EVA 风格设置面板。
- 「電力充足」设置入口与备用入口。
- LOGO 归位与 POST 联动、媒体后台恢复、界面细节优化。
- 修复设置面板绘制崩溃与后台进程连接问题。

[完整更新日志 / Full changelog](CHANGELOG.md)

Alpha 2.3 已作为公开测试版发行，支持 DMG 下载及 Homebrew 安装。独立 Mac 安装、完整模块组合和素材许可仍待验收。

## 技术基础与特别感谢

本项目的技术探索参考了以下开源项目。感谢作者们分享桌面客户端换肤的实现思路，让我们能够在已有探索基础上完成自己的主题。

- [frankxxxxue / Codex_Skin](https://github.com/frankxxxxue/Codex_Skin)
- [charmber / codex-skin](https://github.com/charmber/codex-skin)
- [Finderchangchang / codex-autoskin](https://github.com/Finderchangchang/codex-autoskin)

现有测试包采用本项目的 JavaScript 主题应用脚本及启动动画脚本（`apply-theme.mjs`、`boot-v13.mjs`），通过本地 Chromium DevTools Protocol（CDP）连接客户端渲染环境。运行环境为 [Node.js](https://github.com/nodejs/node)，感谢 Node.js 社区及 Chromium DevTools 团队。

目前可以确认上述三个换肤项目是技术参考，尚未从最终源码确认是否直接复用了其中某个项目的引擎或具体代码。正式开源时将按实际复用情况补全作者、上游项目、版本及许可证，避免错误归属。详见 [第三方声明](THIRD-PARTY-NOTICES.md)。

视觉设计致敬《新世纪福音战士》及其创作团队。本项目并非 OpenAI、khara 或其他权利人的官方产品，也不代表其认可或授权。

## Alpha 2.3 兼容性

| 项目 | 当前测试构建 |
| --- | --- |
| macOS | 26.5 |
| CPU | Apple Silicon（ARM64） |
| ChatGPT Desktop | 26.1120.50957（Build 30866） |
| 启动动画 | V13 |
| Intel Mac / Windows / 其他客户端版本 | 尚未验证 |

请先安装官方 ChatGPT，并使用自己的账号登录。其他版本的兼容性不作保证。

## 安装方式 · Alpha 2.3

**当前已开放实验性测试版安装渠道，不属于已完成正式验收的发行版。** 仅限 Apple Silicon ARM64；macOS 26.5（26.5.0）为本机测试环境，26.6.2 已开放实验性安装测试，尚未验证运行兼容性；请先安装官方 ChatGPT 并登录自己的账号。记录的客户端版本为 26.1120.50957（Build 30866）。

### 方式一：Homebrew

```bash
brew install --cask KakisHuendchen/tap/magi-desktop
```

[Homebrew Tap](https://github.com/KakisHuendchen/homebrew-tap) 已公开并启用实验性 Cask。下载地址和 SHA-256 已与 GitHub 发行附件信息核对，尚未在独立 Mac 上实际执行安装验证。

### 方式二：直接下载 DMG

[下载 macOS ARM64 测试版 DMG](https://github.com/KakisHuendchen/MAGI-Desktop/releases/download/v1.0.0-alpha.2.3/MAGI-Desktop-v1.0.0-alpha.2.3-arm64.dmg) · [发行说明](https://github.com/KakisHuendchen/MAGI-Desktop/releases/tag/v1.0.0-alpha.2.3) · [SHA-256](https://github.com/KakisHuendchen/MAGI-Desktop/releases/download/v1.0.0-alpha.2.3/MAGI-Desktop-v1.0.0-alpha.2.3-arm64.dmg.sha256)

打开 DMG，将 MAGI Desktop.app 拖入 Applications。无需预装 Node.js 或 Homebrew。

### 启动

保存工作，完全退出官方 ChatGPT（Command + Q），双击应用程序目录中的 MAGI Desktop。也可运行：

```bash
open -a "MAGI Desktop"
```

测试包采用 ad-hoc 签名，未经 Apple 公证。Homebrew 不会消除此限制。若 macOS 拦截，请先核对来源及风险；系统允许时可在「系统设置 → 隐私与安全性」对该应用单独批准。不要关闭 Gatekeeper 或全局移除隔离属性。[Apple 官方说明](https://support.apple.com/zh-cn/102445)。

本测试版本尚待素材再分发权、上游许可、安全加固和独立 Mac 安装验收。请在了解限制后测试，不要将 SHA-256 一致理解为安全认证。

## 恢复原版与卸载

保存工作并彻底退出 ChatGPT（Command + Q），再正常打开官方 ChatGPT。Alpha 2.3 支持按住 Option 启动以直接进入设置面板。卸载时将 MAGI Desktop.app 移入废纸篓；可自行检查其应用支持目录。不要删除官方 ChatGPT 的数据目录。

## Alpha 2.3 安全、隐私与发布说明

主题通过本地 CDP 调试接口工作。即使接口仅监听回环地址，也不等于经过身份验证；其他本机程序可能访问调试接口。请勿向其他设备暴露该端口，不用时退出客户端。端口身份校验、超时及退出恢复仍需完成发布验收。

诊断日志可能包含隐私内容，不要上传个人账号、聊天记录、日志或本机路径。演示将使用专门创建的测试对话。

正式发布前须核对素材再分发权、上游代码许可证及适用条款，并进行独立 Mac 安装测试。本项目自有代码的许可证待审查后补充。详见 [发行检查清单](RELEASE-CHECKLIST.md)、[khara 创作指南](https://www.khara.co.jp/guideline-en/)、[OpenAI 使用条款](https://openai.com/policies/terms-of-use/)。

---

## English

**MAGI Desktop** is an independent, EVA-02-inspired runtime theme and launcher for ChatGPT Desktop on macOS, with a restrained red-and-black industrial interface.

### 1.1 source preview

[Changes and migration guide (中文)](desktop/UPGRADE-1.1.md) · [Source and build instructions](desktop/README.md) · [Tests](desktop/tests)

The 1.1 launcher resolves AppPorts targets, checks the client signature and uses a private debugging pipe. The HUD pauses sampling when hidden. The menu bar lets you pause the theme without quitting the client. Local testing used ChatGPT 26.1218.51550 (48034) on Apple Silicon with macOS 26.5.

With Xcode Command Line Tools and Node.js 26 installed, run `cd desktop && bash build.sh` from the repository root. Open `desktop/build/MAGI 1.1.app`. This preview uses a geometric M mark. Optional monitoring helpers are supplied locally. The screenshots, DMG, Homebrew instructions and loopback debugging notes below describe Alpha 2.3.

### Alpha 2.3 — Modular System Update

Alpha 2.3 adds 17 configurable modules, a six-page native EVA-style settings panel, a clickable operation-status display, live hardware/network HUD, media controls with background recovery, audio scope, and linked boot/POST animations. Settings take effect on a full restart. The settings UI and entry have been tested locally; complete module combinations and clean-device installation remain unverified. Alpha 2.3 is available as a public pre-release through DMG downloads and Homebrew. See the [changelog](CHANGELOG.md).

### Showcase

The original V13 boot GIF is preserved at the top. The Alpha 2.3 showcase is organized by three functional scenes: navigation/chart styling and settings access; the new-chat live dashboard; and conversation-element refinements. All three new screenshots show the maintainer’s actual Alpha 2.3 interface. Older captures are explicitly labeled and retained in the version-comparison section.

The CPU, RAM, GPU, local gateway RTT, network throughput, clock, media controls and audio waveform are based on local system data. Decorative HUD and POST animations are not security diagnostics. Click the green 「電力充足」 display to open MAGI Settings, then save and fully restart ChatGPT to apply the module configuration.

### Technical foundation and credits

Special thanks to [frankxxxxue/Codex_Skin](https://github.com/frankxxxxue/Codex_Skin), [charmber/codex-skin](https://github.com/charmber/codex-skin), and [Finderchangchang/codex-autoskin](https://github.com/Finderchangchang/codex-autoskin) for sharing their theming approaches.

The test build uses project-local JavaScript scripts (`apply-theme.mjs`, `boot-v13.mjs`) and the local Chromium DevTools Protocol, with bundled [Node.js](https://github.com/nodejs/node). Direct reuse of any reference project's engine has not yet been established; accurate upstream attribution, revisions and license notices will be completed after a source audit. See [Third-party notices](THIRD-PARTY-NOTICES.md).

Visual inspiration: *Neon Genesis Evangelion*. This fan project is not affiliated with or endorsed by OpenAI, khara or other rights holders.

### Compatibility and installation

Recorded local test target: macOS 26.5, Apple Silicon ARM64, ChatGPT Desktop 26.1120.50957 (build 30866). Other versions remain untested. Install the official ChatGPT client first and use your own account.

Alpha 2.3 is available as an experimental public pre-release, not a production release. The [Homebrew tap](https://github.com/KakisHuendchen/homebrew-tap) is enabled for macOS 26.5 and 26.6.2 on ARM64. macOS 26.6.2 is allowed for experimental testing only; runtime compatibility remains unverified. Install with `brew install --cask KakisHuendchen/tap/magi-desktop`, or [download the DMG](https://github.com/KakisHuendchen/MAGI-Desktop/releases/download/v1.0.0-alpha.2.3/MAGI-Desktop-v1.0.0-alpha.2.3-arm64.dmg). The asset URL and SHA-256 match GitHub release metadata; independent Mac installation, security and artwork permission reviews remain pending.

The test build is ad-hoc signed and not notarized. macOS may allow per-app approval under System Settings → Privacy & Security after reviewing the source and risks. Never disable Gatekeeper globally.

To restore the original appearance, quit ChatGPT completely and open the official application normally. Remove MAGI Desktop.app to uninstall.

### Security and release status

Local CDP is not authenticated merely by binding to loopback. Other local software may access the renderer while the debugging interface is enabled. Never expose the interface to other devices. Quit the client when not in use. Process validation, cleanup and cross-device installation still require testing.

Do not upload private chat records, credentials, local logs or personal paths. Source licensing, third-party artwork permissions and applicable client terms remain subject to review before public distribution. See [Release checklist](RELEASE-CHECKLIST.md).
