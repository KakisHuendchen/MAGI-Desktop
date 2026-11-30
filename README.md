<div align="center">

# MAGI Desktop

**让 ChatGPT 桌面端拥有 EVA-02 / MAGI 风格的红黑工业化界面。**

macOS · Apple Silicon · 非官方社区主题

[简体中文](#项目介绍) · [English](#english) · [更新日志 / Changelog](CHANGELOG.md) · [下载 / Releases](https://github.com/KakisHuendchen/MAGI-Desktop/releases)

</div>

> 当前为开发预览。维护者已公开发布本机测试 DMG（Pre-release），尚未完成独立 Mac 安装、安全及素材授权验收；不属于正式发行版。

## 最新开发进展 · v1.0.0-alpha.2.3

**MAGI Modular System Update / モジュール制御**

| 新增系统 | 功能 |
| --- | --- |
| MAGI 三贤人 | CPU、GPU、RAM 实时硬件监控 |
| 通信雷达 | 本地网关延迟及网络流量 |
| 数字时钟 / 状态栏 | 时间、硬件、网络及电源信息 |
| 媒体播放器 | 封面、进度、播放控制，独立后台监督和恢复 |
| 音频示波器 | 主页系统音频波形及音量显示 |
| V13 + POST | LOGO 无缝归位、仪表自检演出 |
| 原生设置面板 | 17 项配置、六页 EVA 风格分类 |
| 设置入口 | 点击「電力充足」打开设置，仪表不可见时使用侧栏备用入口 |

设置保存后需完整退出 ChatGPT 并重新启动。维护者已验证设置面板和设置入口；全部模块组合及独立 Mac 安装尚未验收。

**下载状态：** Alpha 2.3 源码已保存至发行草稿，新版 DMG 尚待构建验证。以下安装链接仍指向此前公开的 local-test 版，不包含上述新功能。

[完整更新日志 / Full changelog](CHANGELOG.md)

## 项目介绍

MAGI Desktop 是一个面向 macOS ChatGPT 桌面客户端的独立主题启动器。灵感来自《新世纪福音战士》中的 MAGI 超级计算机和 EVA-02，采用克制的红黑配色、直角边框、工业化 HUD 和终端风格设计。它保留原客户端功能，在运行时调整界面，而不是重新制作一个聊天客户端。

## Alpha 2.3 · 新版实机界面

![MAGI Alpha 2.3 新版实机界面](assets/magi-alpha23-home.png)

**设置入口 / SETTINGS ACCESS：** 右侧绿色「電力充足」作战状态仪表同时也是设置按钮。单击即可打开原生 MAGI Settings 面板，调整 17 项模块开关；保存后完全退出 ChatGPT 并重新启动，使配置生效。仪表不可见时，使用侧栏的备用设置入口。

**Click 「電力充足」 (POWER / STANDBY) to open MAGI Settings.** The operation display doubles as a settings button. Save the module configuration and fully restart ChatGPT to apply changes.

## 实机效果展示（此前测试版）

### 01 / 开屏动画 · V13

从 NERV 标识的纵轴旋转，到 MAGI 三核心自检、进度条及进入主界面。

![V13 真实开屏动画](assets/boot.gif)

### 02 / 新对话首页

红黑工业化界面、NERVGPT 标识、MAGI 控制台及重新设计的输入框。

![新对话首页实机截图](assets/home.png)

### 03 / 已有对话

侧栏、对话区域、图表与 MAGI HUD 的主题效果。

![已有对话实机开发截图](assets/conversation.png)

> 开屏与首页来自最终主题的真实录屏。已有对话为较早开发版本的实机截图，所有个人聊天标题、项目名称及对话文字均经过遮挡。演示图不是重新绘制的界面；图表细节经过匿名化处理。

## 我们做了哪些改造

| 模块 | 改造内容 |
| --- | --- |
| 开屏动画 | 约 10 秒的独立 V13 动画；纵轴三维旋转、缩放、扫描线、分段进度条和自检风格 HUD |
| MAGI 三核心 | MELCHIOR、BALTHASAR、CASPER 依次点亮；动画等待主题就绪后过渡，自检文字为视觉演出，并非系统安全检测 |
| 新对话首页 | NERV 风格标识、MAGI 控制台、自定义欢迎界面及统一布局 |
| 整体视觉 | 红黑工业化配色、直角控件、边框、间距及悬停效果 |
| 侧边栏与顶栏 | 项目导航、聊天记录、模式切换、按钮和选中状态重新适配 |
| 已有对话 | 用户消息气泡、回答区域、代码块、卡片、图表及底部输入区域的样式调整 |
| 启动器 | 原生 macOS 应用、内置 Node.js，DMG 拖拽安装设计，不依赖预装 Homebrew 或 Node.js |
| 恢复原版 | 运行时换肤，不有意改写官方 App 安装包；退出后正常启动官方客户端即可恢复 |

## 技术基础与特别感谢

本项目的技术探索参考了以下开源项目。感谢作者们分享桌面客户端换肤的实现思路，让我们能够在已有探索基础上完成自己的主题。

- [frankxxxxue / Codex_Skin](https://github.com/frankxxxxue/Codex_Skin)
- [charmber / codex-skin](https://github.com/charmber/codex-skin)
- [Finderchangchang / codex-autoskin](https://github.com/Finderchangchang/codex-autoskin)

现有测试包采用本项目的 JavaScript 主题应用脚本及启动动画脚本（`apply-theme.mjs`、`boot-v13.mjs`），通过本地 Chromium DevTools Protocol（CDP）连接客户端渲染环境。运行环境为 [Node.js](https://github.com/nodejs/node)，感谢 Node.js 社区及 Chromium DevTools 团队。

目前可以确认上述三个换肤项目是技术参考，尚未从最终源码确认是否直接复用了其中某个项目的引擎或具体代码。正式开源时将按实际复用情况补全作者、上游项目、版本及许可证，避免错误归属。详见 [第三方声明](THIRD-PARTY-NOTICES.md)。

视觉设计致敬《新世纪福音战士》及其创作团队。本项目并非 OpenAI、khara 或其他权利人的官方产品，也不代表其认可或授权。

## 兼容性

| 项目 | 当前测试构建 |
| --- | --- |
| macOS | 26.5 |
| CPU | Apple Silicon（ARM64） |
| ChatGPT Desktop | 26.1120.50957（Build 30866） |
| 启动动画 | V13 |
| Intel Mac / Windows / 其他客户端版本 | 尚未验证 |

请先安装官方 ChatGPT，并使用自己的账号登录。其他版本的兼容性不作保证。

## 安装方式（此前公开测试版）

**当前已开放实验性测试版安装渠道，不属于已完成正式验收的发行版。** 仅限 Apple Silicon ARM64；macOS 26.5（26.5.0）为本机测试环境，26.6.2 已开放实验性安装测试，尚未验证运行兼容性；请先安装官方 ChatGPT 并登录自己的账号。记录的客户端版本为 26.1120.50957（Build 30866）。

### 方式一：Homebrew

```bash
brew install --cask shazhudao1412/tap/magi-desktop
```

[Homebrew Tap](https://github.com/shazhudao1412/homebrew-tap) 已公开并启用实验性 Cask。下载地址和 SHA-256 已与 GitHub 发行附件信息核对，尚未在独立 Mac 上实际执行安装验证。

### 方式二：直接下载 DMG

[下载 macOS ARM64 测试版 DMG](https://github.com/KakisHuendchen/MAGI-Desktop/releases/download/v1.0.0-local-test/MAGI-Desktop-v1.0.0-arm64-local-test.dmg) · [发行说明](https://github.com/KakisHuendchen/MAGI-Desktop/releases/tag/v1.0.0-local-test) · [SHA-256](checksums/MAGI-Desktop-v1.0.0-arm64-local-test.dmg.sha256)

打开 DMG，将 MAGI Desktop.app 拖入 Applications。无需预装 Node.js 或 Homebrew。

### 启动

保存工作，完全退出官方 ChatGPT（Command + Q），双击应用程序目录中的 MAGI Desktop。也可运行：

```bash
open -a "MAGI Desktop"
```

测试包采用 ad-hoc 签名，未经 Apple 公证。Homebrew 不会消除此限制。若 macOS 拦截，请先核对来源及风险；系统允许时可在「系统设置 → 隐私与安全性」对该应用单独批准。不要关闭 Gatekeeper 或全局移除隔离属性。[Apple 官方说明](https://support.apple.com/zh-cn/102445)。

本测试版本尚待素材再分发权、上游许可、安全加固和独立 Mac 安装验收。请在了解限制后测试，不要将 SHA-256 一致理解为安全认证。

## 恢复原版与卸载

保存工作并彻底退出 ChatGPT（Command + Q），再正常打开官方 ChatGPT。测试启动器也提供按住 Option 打开以选择原版的方式。卸载时将 MAGI Desktop.app 移入废纸篓；可自行检查其应用支持目录。不要删除官方 ChatGPT 的数据目录。

## 安全、隐私与发布说明

主题通过本地 CDP 调试接口工作。即使接口仅监听回环地址，也不等于经过身份验证；其他本机程序可能访问调试接口。请勿向其他设备暴露该端口，不用时退出客户端。端口身份校验、超时及退出恢复仍需完成发布验收。

诊断日志可能包含隐私内容，不要上传个人账号、聊天记录、日志或本机路径。演示将使用专门创建的测试对话。

正式发布前须核对素材再分发权、上游代码许可证及适用条款，并进行独立 Mac 安装测试。本项目自有代码的许可证待审查后补充。详见 [发行检查清单](RELEASE-CHECKLIST.md)、[khara 创作指南](https://www.khara.co.jp/guideline-en/)、[OpenAI 使用条款](https://openai.com/policies/terms-of-use/)。

---

## English

**MAGI Desktop** is an independent, EVA-02-inspired runtime theme and launcher for ChatGPT Desktop on macOS, with a restrained red-and-black industrial interface.

### Alpha 2.3 — Modular System Update

The maintainer's current preview adds 17 configurable modules, a six-page native EVA-style settings panel, a clickable operation-status display, live hardware/network HUD, media controls with background recovery, audio scope, and linked boot/POST animations. Settings take effect on a full restart. The settings UI and entry have been tested locally; complete module combinations and clean-device installation remain unverified. The source snapshot is stored in a release draft. The download and Homebrew links below still install the earlier local-test DMG, not Alpha 2.3. See the [changelog](CHANGELOG.md).

### Showcase (earlier build)

See the three real captures in the Chinese showcase above: the V13 startup animation and new-chat screen from the final theme recording, plus an anonymized screenshot of an earlier conversation-interface development build. Private chat titles, project names and conversation text have been masked. The media files are being prepared for repository upload.

### What's changed

- V13 cinematic boot sequence with approximately ten seconds of animation, Y-axis rotation, scaling, scanning and segmented progress.
- Three MAGI cores (MELCHIOR, BALTHASAR, CASPER), decorative diagnostic HUD and theme-readiness transition.
- Redesigned new-chat home, logo, welcome area and MAGI console.
- Red-and-black colors, square controls, themed navigation, top bar, message bubbles, code blocks, cards, charts and composer.
- Standalone macOS launcher, bundled Node.js, drag-and-drop DMG design and reversible runtime theming. The official application bundle is not intentionally modified.

### Technical foundation and credits

Special thanks to [frankxxxxue/Codex_Skin](https://github.com/frankxxxxue/Codex_Skin), [charmber/codex-skin](https://github.com/charmber/codex-skin), and [Finderchangchang/codex-autoskin](https://github.com/Finderchangchang/codex-autoskin) for sharing their theming approaches.

The test build uses project-local JavaScript scripts (`apply-theme.mjs`, `boot-v13.mjs`) and the local Chromium DevTools Protocol, with bundled [Node.js](https://github.com/nodejs/node). Direct reuse of any reference project's engine has not yet been established; accurate upstream attribution, revisions and license notices will be completed after a source audit. See [Third-party notices](THIRD-PARTY-NOTICES.md).

Visual inspiration: *Neon Genesis Evangelion*. This fan project is not affiliated with or endorsed by OpenAI, khara or other rights holders.

### Compatibility and installation

Recorded local test target: macOS 26.5, Apple Silicon ARM64, ChatGPT Desktop 26.1120.50957 (build 30866). Other versions remain untested. Install the official ChatGPT client first and use your own account.

The local-test build is available as an experimental public pre-release, not a production release. The [Homebrew tap](https://github.com/shazhudao1412/homebrew-tap) is enabled for macOS 26.5 and 26.6.2 on ARM64. macOS 26.6.2 is allowed for experimental testing only; runtime compatibility remains unverified. Install with `brew install --cask shazhudao1412/tap/magi-desktop`, or [download the DMG](https://github.com/KakisHuendchen/MAGI-Desktop/releases/download/v1.0.0-local-test/MAGI-Desktop-v1.0.0-arm64-local-test.dmg). The asset URL and SHA-256 match GitHub release metadata; independent Mac installation, security and artwork permission reviews remain pending.

The test build is ad-hoc signed and not notarized. macOS may allow per-app approval under System Settings → Privacy & Security after reviewing the source and risks. Never disable Gatekeeper globally.

To restore the original appearance, quit ChatGPT completely and open the official application normally. Remove MAGI Desktop.app to uninstall.

### Security and release status

Local CDP is not authenticated merely by binding to loopback. Other local software may access the renderer while the debugging interface is enabled. Never expose the interface to other devices. Quit the client when not in use. Process validation, cleanup and cross-device installation still require testing.

Do not upload private chat records, credentials, local logs or personal paths. Source licensing, third-party artwork permissions and applicable client terms remain subject to review before public distribution. See [Release checklist](RELEASE-CHECKLIST.md).
