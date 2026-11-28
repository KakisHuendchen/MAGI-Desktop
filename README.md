<div align="center">

# MAGI Desktop

**An industrial red-and-black desktop theme inspired by the MAGI system.**

macOS · Apple Silicon · Independent community project

![MAGI Desktop animated design preview](assets/magi-preview.gif)

*Compact animated design preview: startup sequence, home screen and chat workspace. This is a reconstruction with placeholder artwork and sample data, not a screen recording of the released application.*

[简体中文](#简体中文) · [Compatibility](#compatibility) · [Credits](#credits)

</div>

> **Development preview.** A private local test DMG has been built and statically checked; no public installer has been approved for distribution. The reviewed source and public DMG are pending. Do not treat this documentation preview as an available download.

## Features

- Cinematic 3D startup with continuous Y-axis rotation and a ten-second MAGI boot sequence.
- Industrial red-and-black interface, square controls and themed sidebars.
- Triple-core status animation, diagnostic-style HUD and segmented progress bar.
- The startup overlay waits for the theme readiness signal before revealing the client under normal conditions; timeout and failure paths must be tested.
- Independent macOS launcher, bundled JavaScript runtime and reversible runtime theming. No official application bundle is included or intentionally modified.

## Compatibility

| Component | Local test build |
| --- | --- |
| macOS | 26.5 |
| Architecture | Apple Silicon (ARM64) |
| ChatGPT Desktop | 26.1120.50957 (build 30866) |
| Boot sequence | V13 |
| Public release | Pending |

These are the recorded build/test targets, not a guarantee of compatibility with other versions. The official ChatGPT app must already be installed in Applications. Users sign in with their own account.

## Installation (private test / planned public release)

For authorized private testers, use the matching local-test DMG once the maintainer has attached it to a private release. The public release is not available yet. [Releases](https://github.com/shazhudao1412/MAGI-Desktop/releases).

Expected SHA-256 for the existing local test DMG (not a future rebuilt binary):

```text
fd52c930c1de40687d07a0fb025369362c995bb7210bd2681c90f0b6118baff0
```

Installation steps:

1. Download the ARM64 DMG and its matching checksum.
2. Open the DMG and drag MAGI Desktop.app to Applications.
3. Launch MAGI Desktop. No Terminal, Homebrew or separately installed Node.js is required.
4. If the developer cannot be verified, review the source, checksum and risks first. On an eligible Mac, macOS may allow approval for this specific app through **System Settings → Privacy & Security → Open Anyway**. Do not disable Gatekeeper globally. Managed Macs may block this exception. [Apple guidance](https://support.apple.com/en-us/102445).

The planned community build uses local ad-hoc signing and is not notarized. This does not constitute a security endorsement. Cross-device installation has not yet been verified.

## Restore or uninstall

Save your work, quit ChatGPT completely, then launch the official ChatGPT app normally. The current launcher also offers an original mode when opened with Option held down. To uninstall, quit ChatGPT and remove MAGI Desktop.app. Optional generated files are stored under `~/Library/Application Support/MAGI Desktop`; review them before deleting. Never delete the official ChatGPT data folder.

## Security and privacy

The existing prototype uses the local Chromium DevTools Protocol (CDP). A loopback listener is not authenticated merely because it binds to localhost; other local software may be able to access the renderer while the debugging interface is enabled. Process identity, port ownership, target selection, timeout and cleanup require release verification. Never expose the interface to other devices. Quit the client when not in use to close its debugging listener.

Diagnostics are local and may contain private information. Do not upload logs, account data, personal chat screenshots or developer-specific paths. The current release kit contains synthetic demo content only. No account credentials or official client binary are included in this kit.

## Credits

Thanks to these projects for prior technical exploration and inspiration:

- [frankxxxxue/Codex_Skin](https://github.com/frankxxxxue/Codex_Skin)
- [charmber/codex-skin](https://github.com/charmber/codex-skin)
- [Finderchangchang/codex-autoskin](https://github.com/Finderchangchang/codex-autoskin)

The existing test installer bundles [Node.js](https://github.com/nodejs/node) and its license. See [Third-party notices](THIRD-PARTY-NOTICES.md). Reference projects are not claimed as runtime dependencies; exact reused-code attribution must be completed from the final source audit.

Visual inspiration: *Neon Genesis Evangelion*, including the MAGI and EVA-02 design language. This independent fan project is not affiliated with OpenAI, khara, or other rights holders. Original third-party logos are not included in this documentation kit. Rights to use or redistribute them are not granted by this project. See [khara's fan creation guidelines](https://www.khara.co.jp/guideline-en/), [OpenAI Terms of Use](https://openai.com/policies/terms-of-use/) and [brand guidelines](https://openai.com/brand/). Public source and binaries remain subject to authorization and applicable terms. An open-source license does not override them.

## License and release status

A license for project-owned code will be added after source ownership and third-party obligations are reviewed. See the [release checklist](RELEASE-CHECKLIST.md). This documentation kit does not contain a public installer or the full engine source.

---

## 简体中文

MAGI Desktop 是一款独立的 macOS 桌面主题原型，采用 EVA 启发的红黑工业化设计。支持三维纵轴启动动画、10 秒启动序列、MAGI 三核心、自检 HUD、侧栏和聊天界面换肤。

**当前为开发预览，公开安装包尚未发布。** 上面的 GIF 是以现有设计为参考重新绘制的演示，使用原创占位图形和虚构内容，不是实际录屏。

预计公开版安装方式：在 Releases 下载 ARM64 DMG → 拖入 Applications → 双击运行。需要先安装官方 ChatGPT；不需要预装 Node.js 或 Homebrew，也不需要终端。未经公证的社区版本首次运行时可能需要在「系统设置 → 隐私与安全性」中单独批准。不要关闭系统安全功能。

当前测试构建对应 macOS 26.5、Apple Silicon、ChatGPT Desktop 26.1120.50957（30866）。其它版本尚未验证。恢复原版请先完全退出客户端，再正常打开官方 ChatGPT。

本项目不属于 OpenAI 或 Khara 官方产品；第三方素材及客户端使用条款仍需核实。公开安装包须通过安全加固和独立 Mac 验收后再发布。