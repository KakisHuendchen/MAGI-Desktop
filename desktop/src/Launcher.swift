import AppKit
import Foundation
import Darwin

private struct Configuration: Codable {
    let schema: Int
    var modules: [String: Bool]
    static let initial = Configuration(schema: 2, modules: [
        "theme": true, "logo": true, "clock": true, "triad": true,
        "radar": true, "media": false, "audio": false, "status": true,
        "battle": true, "background": true, "watermark": true,
        "composer": true, "details": true, "scrollbar": true, "boot": false
    ])
    static let path = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/MAGI-Desktop/config/optimized.json")

    static func load() throws -> Configuration {
        guard FileManager.default.fileExists(atPath: path.path) else { return initial }
        let saved = try JSONDecoder().decode(Self.self, from: Data(contentsOf: path))
        guard saved.schema == 2 else { throw CocoaError(.fileReadUnsupportedScheme) }
        var merged = initial
        merged.modules.merge(saved.modules) { _, value in value }
        return merged
    }

    func save() throws {
        try FileManager.default.createDirectory(at: Self.path.deletingLastPathComponent(),
            withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: Self.path, options: .atomic)
    }
}

private func color(_ rgb: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

@MainActor
private final class Surface: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        color(0x100e10).setFill()
        bounds.fill()
        color(0x23191c).setFill()
        for x: CGFloat in [22, 309] {
            NSBezierPath(roundedRect: NSRect(x:x, y:151, width:273, height:332),
                         xRadius:10, yRadius:10).fill()
        }
        color(0x381c22).setFill()
        NSBezierPath(roundedRect: NSRect(x:22, y:84, width:560, height:55),
                     xRadius:10, yRadius:10).fill()
        color(0x784036).setFill()
        for x: CGFloat in [38, 325] { NSRect(x:x, y:188, width:241, height:1).fill() }
        color(0xe25a46).setFill()
        for i in 0..<7 {
            let stripe = NSBezierPath()
            let x = 504 + CGFloat(i)*11
            stripe.move(to: NSPoint(x:x, y:60))
            stripe.line(to: NSPoint(x:x+9, y:43))
            stripe.line(to: NSPoint(x:x+15, y:43))
            stripe.line(to: NSPoint(x:x+6, y:60))
            stripe.close()
            stripe.fill()
        }
    }
}

@MainActor
private final class Launcher: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let settingsOnly = CommandLine.arguments.contains("--settings")
    private var statusItem: NSStatusItem?
    private let status = NSMenuItem(title: "MAGI 1.1", action:nil, keyEquivalent:"")
    private let start = NSMenuItem(title:"启动 MAGI", action:#selector(begin), keyEquivalent:"")
    private let pause = NSMenuItem(title:"暂停 MAGI 主题", action:#selector(togglePause), keyEquivalent:"")
    private let lifetime = NSMenuItem(title:"随 ChatGPT 退出", action:nil, keyEquivalent:"")
    private let quit = NSMenuItem(title:"退出 MAGI", action:#selector(exitApp), keyEquivalent:"q")
    private var panel: NSWindow?
    private var controls: [String: NSSwitch] = [:]
    private var config = Configuration.initial
    private var waiting = false
    private var paused = false
    private var closing = false
    private var child: Process?
    private var errorSource: DispatchSourceRead?
    private var errorReader: FileHandle?
    private var tail = Data()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = NSAppearance(named:.darkAqua)
        if settingsOnly { showSettings(); return }
        let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        statusItem = item
        item.button?.title = "MAGI"
        item.button?.font = .monospacedSystemFont(ofSize:13, weight:.bold)
        let menu = NSMenu()
        menu.autoenablesItems = false
        status.isEnabled = false
        lifetime.isEnabled = false
        let settings = NSMenuItem(title:"外观设置…", action:#selector(showSettings), keyEquivalent:",")
        for entry in [status, .separator(), start, settings, .separator(), pause, lifetime, quit] {
            entry.target = self
            menu.addItem(entry)
        }
        item.menu = menu
        updateMenu()
        begin()
    }

    private func updateMenu() {
        let running = child != nil
        if running {
            status.title = paused ? "MAGI 1.1 · 已暂停" : "MAGI 1.1 · 运行中"
        } else {
            status.title = waiting ? "等待 ChatGPT 退出" : "MAGI 1.1 · 未启动"
        }
        statusItem?.button?.toolTip = status.title
        start.isHidden = running
        start.title = waiting ? "取消等待" : "启动 MAGI"
        pause.isHidden = !running
        pause.title = paused ? "恢复 MAGI 主题" : "暂停 MAGI 主题"
        lifetime.isHidden = !running
        quit.isHidden = running
        quit.keyEquivalent = running ? "" : "q"
    }

    @objc private func togglePause() {
        guard let process = child, process.isRunning, !closing else { return }
        if kill(process.processIdentifier, paused ? SIGUSR2 : SIGTERM) == 0 {
            paused.toggle()
            updateMenu()
        }
    }

    private var chatIsOpen: Bool {
        NSWorkspace.shared.runningApplications.contains {
            !$0.isTerminated && (["com.openai.codex", "com.openai.codex.appports.stub",
                "com.openai.chatgpt"].contains($0.bundleIdentifier ?? "") ||
                $0.bundleURL?.lastPathComponent == "ChatGPT.app")
        }
    }

    private func alert(_ title: String, _ detail: String) {
        NSApp.activate(ignoringOtherApps:true)
        let notice = NSAlert()
        notice.messageText = title
        notice.informativeText = detail
        notice.addButton(withTitle:"好")
        notice.runModal()
    }

    @objc private func begin() {
        guard child == nil, !closing, !settingsOnly else { return }
        if waiting { stopWaiting(); return }
        if !chatIsOpen { launch(); return }
        NSApp.activate(ignoringOtherApps:true)
        let notice = NSAlert()
        notice.messageText = "ChatGPT 正在运行"
        notice.informativeText = "MAGI 需要随 ChatGPT 一起启动。你可以先继续工作，准备好后在 ChatGPT 按 ⌘Q 退出。MAGI 会自动重新打开它。"
        notice.addButton(withTitle:"等退出后启动")
        notice.addButton(withTitle:"设置")
        notice.addButton(withTitle:"取消").keyEquivalent = "\u{1b}"
        switch notice.runModal() {
        case .alertFirstButtonReturn:
            waiting = true
            NSWorkspace.shared.notificationCenter.addObserver(self,
                selector:#selector(workspaceTerminated(_:)), name:NSWorkspace.didTerminateApplicationNotification, object:nil)
            updateMenu()
            checkExit()
        case .alertSecondButtonReturn: showSettings()
        default: NSApp.terminate(nil)
        }
    }

    private func stopWaiting() {
        waiting = false
        NSWorkspace.shared.notificationCenter.removeObserver(self,
            name:NSWorkspace.didTerminateApplicationNotification, object:nil)
        updateMenu()
    }

    @objc private func workspaceTerminated(_ note: Notification) {
        DispatchQueue.main.async { [weak self] in self?.checkExit() }
    }

    private func checkExit() {
        guard waiting, !chatIsOpen else { return }
        // Give the previous instance time to release its single-instance lock.
        DispatchQueue.main.asyncAfter(deadline:.now()+0.6) { [weak self] in
            guard let self, self.waiting, !self.closing, !self.chatIsOpen else { return }
            self.stopWaiting()
            self.launch()
        }
    }

    private func launch() {
        guard let root = Bundle.main.resourceURL, child == nil, !settingsOnly else { return }
        let process = Process()
        let bundled = root.appendingPathComponent("node/bin/node")
        let pathFile = root.appendingPathComponent("node-path.txt")
        let runtime: URL
        if FileManager.default.isExecutableFile(atPath: bundled.path) {
            runtime = bundled
        } else if let path = try? String(contentsOf: pathFile, encoding: .utf8)
            .trimmingCharacters(in: .newlines), path.hasPrefix("/"),
            FileManager.default.isExecutableFile(atPath: path) {
            runtime = URL(fileURLWithPath: path)
        } else {
            alert("找不到 Node.js 26", "请检查本机 Node.js 路径，或重新构建 MAGI。")
            NSApp.terminate(nil)
            return
        }
        process.executableURL = runtime
        var environment = ProcessInfo.processInfo.environment
        for key in ["NODE_OPTIONS", "NODE_PATH", "NODE_V8_COVERAGE"] { environment.removeValue(forKey:key) }
        process.environment = environment
        process.arguments = ["--disable-sigusr1", root.appendingPathComponent("main.mjs").path]
        process.currentDirectoryURL = root
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        let errors = Pipe()
        process.standardError = errors
        let reader = errors.fileHandleForReading
        let fd = reader.fileDescriptor
        guard fcntl(fd, F_SETFL, O_NONBLOCK) != -1 else {
            alert("无法启动 MAGI", "无法创建诊断通道。")
            NSApp.terminate(nil)
            return
        }
        let source = DispatchSource.makeReadSource(fileDescriptor:fd, queue:.main)
        source.setEventHandler { [weak self] in self?.drain() }
        source.setCancelHandler { try? reader.close() }
        errorSource = source
        errorReader = reader
        source.resume()
        process.terminationHandler = { [weak self] proc in
            DispatchQueue.main.async { self?.finished(proc.terminationStatus) }
        }
        do {
            try process.run()
            child = process
            paused = false
            updateMenu()
        } catch {
            source.cancel()
            alert("MAGI 启动失败", error.localizedDescription)
            NSApp.terminate(nil)
        }
    }

    // Keep only the last 2 KiB. Never save the client's output to disk.
    private func drain() {
        guard let reader = errorReader else { return }
        var bytes = [UInt8](repeating:0, count:4096)
        for _ in 0..<16 {
            let n = read(reader.fileDescriptor, &bytes, bytes.count)
            if n == 0 { errorSource?.cancel(); errorReader = nil; break }
            if n < 0 { break }
            tail.append(contentsOf:bytes.prefix(n))
            if tail.count > 2048 { tail = Data(tail.suffix(2048)) }
        }
    }

    private func finished(_ code: Int32) {
        drain()
        errorSource?.cancel()
        errorSource = nil
        errorReader = nil
        child = nil
        if closing { return }
        updateMenu()
        if code != 0 {
            let msg = String(decoding:tail, as:UTF8.self).split(whereSeparator: { $0.isNewline })
                .suffix(3).joined(separator:"\n")
            alert("MAGI 未能继续运行", msg.isEmpty ? "请检查 ChatGPT 是否已安装并可正常启动。" : String(msg.suffix(360)))
        }
        NSApp.terminate(nil)
    }

    @objc private func exitApp() { NSApp.terminate(nil) }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        closing = true
        stopWaiting()
        // Chromium needs the Node end of its private pipe until ChatGPT quits.
        if let process = child, process.isRunning {
            kill(process.processIdentifier, SIGTERM)
        }
        return .terminateNow
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    @objc private func showSettings() {
        if panel == nil { makePanel() }
        if panel?.isVisible != true {
            do { config = try Configuration.load() }
            catch {
                alert("无法读取 MAGI 设置", "请检查 optimized.json 的格式和读写权限。已有文件将保留。")
                if settingsOnly { NSApp.terminate(nil) }
                return
            }
            populate(config)
        }
        NSApp.activate(ignoringOtherApps:true)
        panel?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        if settingsOnly { NSApp.terminate(nil) }
    }

    private func populate(_ data: Configuration) {
        for (key, control) in controls { control.state = data.modules[key] == true ? .on : .off }
        masterChanged()
    }

    @objc private func masterChanged() {
        for (key, control) in controls where key != "theme" {
            control.isEnabled = controls["theme"]?.state == .on
        }
    }

    @objc private func defaults() { populate(.initial) }
    @objc private func cancel() { panel?.close() }
    @objc private func save() {
        for (key, control) in controls { config.modules[key] = control.state == .on }
        do {
            try config.save()
            if let process = child, process.isRunning, !closing {
                kill(process.processIdentifier, SIGHUP)
            }
            panel?.close()
        } catch { alert("设置未保存", error.localizedDescription) }
    }

    private func makePanel() {
        let bounds = NSRect(x:0, y:0, width:604, height:550)
        let window = NSWindow(contentRect:bounds,
            styleMask:[.titled, .closable, .fullSizeContentView], backing:.buffered, defer:false)
        window.title = "MAGI 外观设置"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.delegate = self
        let view = Surface(frame:bounds)
        window.contentView = view
        window.center()
        panel = window

        func label(_ text: String, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ size: CGFloat,
                   _ rgb: UInt32, _ weight: NSFont.Weight = .regular, mono: Bool = false) {
            let field = NSTextField(labelWithString:text)
            field.font = mono ? .monospacedSystemFont(ofSize:size, weight:weight)
                              : .systemFont(ofSize:size, weight:weight)
            field.textColor = color(rgb)
            field.frame = NSRect(x:x, y:y, width:w, height:ceil(size * 1.5) + 2)
            view.addSubview(field)
        }

        func toggle(_ key: String, _ title: String, _ x: CGFloat, _ y: CGFloat) {
            let control = NSSwitch()
            control.controlSize = .regular
            control.sizeToFit()
            control.setAccessibilityLabel(title)
            control.setAccessibilityIdentifier(key)
            control.frame.origin = NSPoint(x:x - control.frame.width, y:y - control.frame.height/2)
            if key == "theme" {
                control.target = self
                control.action = #selector(masterChanged)
            }
            controls[key] = control
            view.addSubview(control)
        }

        label("MAGI", 21, 32, 85, 29, 0xf36c50, .bold, mono:true)
        label("外观设置", 111, 36, 168, 22, 0xfff3eb, .semibold)
        label("EVA-02  /  1.1", 360, 43, 138, 12, 0xc49582, .medium, mono:true)
        label("启用 MAGI 主题", 36, 91, 390, 15, 0xfff3eb, .semibold)
        label("关闭后使用 ChatGPT 原有外观，保留各项偏好。", 36, 113, 432, 12, 0xd7b8b1)
        toggle("theme", "启用 MAGI 主题", 565, 111.5)

        typealias Row = (String, String, String?)
        func group(_ title: String, x: CGFloat, rows: [Row]) {
            label(title, x+15, 159, 240, 14, 0xf3956b, .semibold)
            for (i, row) in rows.enumerated() {
                let y = 211 + CGFloat(i)*41
                label(row.1, x+15, y - (row.2 == nil ? 10 : 18), 192, 14, 0xf4e9e5, .medium)
                if let description = row.2 { label(description, x+15, y+1, 195, 11, 0xc6ada6) }
                toggle(row.0, row.1, x+256, y)
            }
        }

        group("界面装饰", x:22, rows:[
            ("logo", "首页标志", nil),
            ("background", "背景纹理", nil),
            ("watermark", "水印", nil),
            ("composer", "输入框样式", nil),
            ("details", "侧栏细节", nil),
            ("scrollbar", "滚动条样式", nil),
            ("boot", "启动时短暂淡入", "下次启动时生效")
        ])
        group("仪表与监测", x:309, rows:[
            ("clock", "数字时钟", nil),
            ("triad", "三贤人", "CPU、GPU 与内存占用"),
            ("radar", "网络流量", nil),
            ("status", "系统状态", nil),
            ("battle", "作战仪表", nil),
            ("media", "媒体播放", "仅显示进度和封面"),
            ("audio", "音频示波器", "需要系统音频录制权限")
        ])

        func button(_ title: String, _ action: Selector, _ x: CGFloat, _ w: CGFloat, _ key: String = "") {
            let b = NSButton(title:title, target:self, action:action)
            b.bezelStyle = .rounded
            b.keyEquivalent = key
            b.frame = NSRect(x:x, y:501, width:w, height:32)
            view.addSubview(b)
        }
        button("恢复默认", #selector(defaults), 18, 105)
        button("取消", #selector(cancel), 386, 82, "\u{1b}")
        button("保存设置", #selector(save), 475, 111, "\r")
    }
}

MainActor.assumeIsolated {
    let application = NSApplication.shared
    let launcher = Launcher()
    application.delegate = launcher
    withExtendedLifetime(launcher) { application.run() }
}
