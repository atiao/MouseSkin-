import AppKit
import CoreGraphics
import Foundation

// MARK: - 调试日志（MEOW_DEBUG=1 时写入 /tmp/meow_debug.log）

let gDebugLog = ProcessInfo.processInfo.environment["MEOW_DEBUG"] != nil

func dlog(_ s: String) {
    guard gDebugLog else { return }
    let line = "[\(String(format: "%.3f", CACurrentMediaTime()))] \(s)\n"
    let url = URL(fileURLWithPath: "/tmp/meow_debug.log")
    if let h = try? FileHandle(forWritingTo: url) {
        h.seekToEndOfFile()
        h.write(line.data(using: .utf8)!)
        try? h.close()
    } else {
        try? line.data(using: .utf8)?.write(to: url)
    }
}

// MARK: - 隐藏 / 恢复系统指针（全局，无需辅助功能权限）

var gCursorHideCounts: [CGDirectDisplayID: Int] = [:]

func activeDisplays() -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    if count == 0 { return [] }
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetActiveDisplayList(count, &ids, &count)
    return Array(ids.prefix(Int(count)))
}

func hideSystemCursor() {
    // 长时间运行后把累计的隐藏计数配平重置，避免无限累加
    if gCursorHideCounts.values.reduce(0, +) > 300 { showSystemCursor() }
    for id in activeDisplays() {
        if CGDisplayHideCursor(id) == .success {
            gCursorHideCounts[id, default: 0] += 1
        }
    }
}

func showSystemCursor() {
    for (id, n) in gCursorHideCounts {
        for _ in 0..<n { CGDisplayShowCursor(id) }
    }
    gCursorHideCounts.removeAll()
}

// MARK: - 覆盖层窗口（点击穿透、置顶、不抢焦点）

final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

final class OverlayView: NSView {
    weak var brain: CatBrain?
    var renderer: PetRenderer = VectorCatRenderer()
    var screenOrigin: CGPoint = .zero
    var active = true

    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard active, let brain = brain, let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.clear(bounds)
        let s = brain.sizeScale
        let vx = brain.pos.x - screenOrigin.x
        let vy = brain.pos.y - screenOrigin.y
        let m: CGFloat = 320 * s
        let near = vx > -m && vx < bounds.width + m && vy > -m && vy < bounds.height + m
        guard near || !brain.particles.isEmpty else { return }
        renderer.draw(ctx: ctx, pose: brain.pose, particles: brain.particles, origin: screenOrigin)
    }
}

// MARK: - 应用代理

final class AppDelegate: NSObject, NSApplicationDelegate {
    let brain = CatBrain()
    var renderer: PetRenderer = VectorCatRenderer()
    var themePack: AssetPack?
    var packSound: PackSoundPlayer?

    var panels: [OverlayPanel] = []
    var views: [OverlayView] = []
    var timer: Timer?
    var statusItem: NSStatusItem!
    var lastTick: CFTimeInterval = CACurrentMediaTime()
    var hideTick = 0
    var totalTicks = 0
    var sigSources: [DispatchSourceSignal] = []

    var coatIndex = 0
    var sizeIndex = 1
    var paused = false
    var themeScale: CGFloat = 1.0

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        dlog("didFinishLaunching screens=\(NSScreen.screens.count)")

        let args = CommandLine.arguments
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "coatIndex") != nil {
            coatIndex = min(max(defaults.integer(forKey: "coatIndex"), 0), Coats.all.count - 1)
        }
        if defaults.object(forKey: "sizeIndex") != nil {
            sizeIndex = min(max(defaults.integer(forKey: "sizeIndex"), 0), Sizes.all.count - 1)
        }

        // 可选：--theme <素材包目录> 用图片素材包接管渲染（默认用内置矢量小猫，全程静音）
        if let ti = args.firstIndex(of: "--theme"), ti + 1 < args.count {
            let raw = args[ti + 1]
            var dir = URL(fileURLWithPath: raw)
            if !raw.hasPrefix("/") {
                // 相对路径：`open build/MeowCursor.app --args --theme packs/xxx` 时进程 cwd 是 `/`，
                // 因此先看仓库根目录（.app 上两级），再看当前工作目录，让两种启动方式都能用相对路径
                let repo = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent(raw)
                let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(raw)
                let fm = FileManager.default
                if fm.fileExists(atPath: repo.appendingPathComponent("manifest.json").path) { dir = repo }
                else if fm.fileExists(atPath: cwd.appendingPathComponent("manifest.json").path) { dir = cwd }
                else { dir = repo }
            }
            do {
                let pack = try ThemeLoader.loadPack(from: dir)
                themePack = pack
                renderer = SpriteRenderer(pack: pack)
                themeScale = pack.scale
                brain.anchorX = pack.follow.x
                brain.anchorY = pack.follow.y
                brain.particlesEnabled = pack.particles
                let soundOn = args.contains("--sound")
                packSound = PackSoundPlayer(pack: pack, enabled: soundOn)
                dlog("theme loaded: \(pack.name) frames=\(pack.frameCount) sounds=\(pack.soundNames)")
            } catch {
                NSLog("MeowCursor: 素材包加载失败：\(error)")
                dlog("theme load FAILED: \(error)")
            }
        }
        // 只有素材包带声音且显式传 --sound 时才会收到事件；内置矢量小猫不注册任何发声回调
        brain.onSound = { [weak self] event in
            self?.packSound?.play(event)
        }

        brain.configure(coat: Coats.all[coatIndex], size: Sizes.all[sizeIndex].scale * themeScale)
        brain.resetPosition(NSEvent.mouseLocation)

        buildPanels()
        setupStatusItem()
        startTimer()
        hideSystemCursor()
        installSignalHandlers()

        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(systemWake), name: NSWorkspace.didWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(systemWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        showSystemCursor()
    }

    // MARK: 窗口

    func buildPanels() {
        for p in panels { p.orderOut(nil) }
        panels.removeAll()
        views.removeAll()
        for screen in NSScreen.screens {
            let panel = OverlayPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                     backing: .buffered, defer: false)
            panel.level = .screenSaver
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.isMovable = false
            panel.isMovableByWindowBackground = false
            panel.acceptsMouseMovedEvents = false
            panel.isReleasedWhenClosed = false
            panel.animationBehavior = .none
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            let view = OverlayView(frame: NSRect(origin: .zero, size: screen.frame.size))
            view.brain = brain
            view.renderer = renderer
            view.screenOrigin = screen.frame.origin
            view.autoresizingMask = [.width, .height]
            panel.contentView = view
            panel.orderFrontRegardless()
            panels.append(panel)
            views.append(view)
        }
    }

    @objc func screensChanged() {
        if !paused {
            buildPanels()
            showSystemCursor()
            hideSystemCursor()
        }
    }

    @objc func systemWake() {
        if !paused { hideSystemCursor() }
    }

    // MARK: 计时器

    func startTimer() {
        let t = Timer(timeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        lastTick = CACurrentMediaTime()
    }

    func tick() {
        let now = CACurrentMediaTime()
        let dt = now - lastTick
        lastTick = now
        guard !paused else { return }

        let p = NSEvent.mouseLocation
        let down = (NSEvent.pressedMouseButtons & 1) != 0
        brain.update(dt: CGFloat(dt), pointer: p, down: down)

        totalTicks += 1
        if gDebugLog && totalTicks == 150, let v = views.first {
            let pdf = v.dataWithPDF(inside: v.bounds)
            try? pdf.write(to: URL(fileURLWithPath: "/tmp/meow_view.pdf"))
            dlog("pdf snapshot bytes=\(pdf.count)")
        }
        if gDebugLog && totalTicks % 360 == 0 {
            dlog("tick pos=\(brain.pos) pointer=\(p) sit=\(brain.sit) nap=\(brain.nap) gait=\(brain.gait)")
        }

        hideTick += 1
        if hideTick >= 90 {
            hideTick = 0
            hideSystemCursor()
        }

        let s = brain.sizeScale
        let m: CGFloat = 320 * s
        let hasParticles = !brain.particles.isEmpty
        for v in views {
            let vx = brain.pos.x - v.screenOrigin.x
            let vy = brain.pos.y - v.screenOrigin.y
            let near = vx > -m && vx < v.bounds.width + m && vy > -m && vy < v.bounds.height + m
            if near || hasParticles { v.needsDisplay = true }
        }
    }

    // MARK: 状态栏菜单

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "🐱"
        statusItem.button?.toolTip = "喵喵指针"
        rebuildMenu()
    }

    func rebuildMenu() {
        let menu = NSMenu()
        let head = NSMenuItem(title: paused ? "喵喵指针 · 已暂停" : "喵喵指针 · 运行中", action: nil, keyEquivalent: "")
        head.isEnabled = false
        menu.addItem(head)

        if let pack = themePack {
            let t = NSMenuItem(title: "素材包：\(pack.name)", action: nil, keyEquivalent: "")
            t.isEnabled = false
            menu.addItem(t)
        }

        let pauseItem = NSMenuItem(title: paused ? "继续喵喵指针" : "暂停（恢复系统指针）",
                                   action: #selector(togglePause), keyEquivalent: "p")
        pauseItem.target = self
        menu.addItem(pauseItem)
        menu.addItem(.separator())

        // 毛色仅内置矢量猫可用
        if themePack == nil {
            let coatItem = NSMenuItem(title: "毛色", action: nil, keyEquivalent: "")
            let coatMenu = NSMenu()
            for (i, c) in Coats.all.enumerated() {
                let it = NSMenuItem(title: c.name, action: #selector(selectCoat(_:)), keyEquivalent: "")
                it.target = self
                it.tag = i
                it.state = i == coatIndex ? .on : .off
                coatMenu.addItem(it)
            }
            coatItem.submenu = coatMenu
            menu.addItem(coatItem)
        }

        let sizeItem = NSMenuItem(title: "体型", action: nil, keyEquivalent: "")
        let sizeMenu = NSMenu()
        for (i, s) in Sizes.all.enumerated() {
            let it = NSMenuItem(title: s.name, action: #selector(selectSize(_:)), keyEquivalent: "")
            it.target = self
            it.tag = i
            it.state = i == sizeIndex ? .on : .off
            sizeMenu.addItem(it)
        }
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)
        menu.addItem(.separator())

        let tip = NSMenuItem(title: "单击 = 挥爪　双击 = 打滚撒娇（静音运行）", action: nil, keyEquivalent: "")
        tip.isEnabled = false
        menu.addItem(tip)

        let quitItem = NSMenuItem(title: "退出喵喵指针", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc func togglePause() {
        paused.toggle()
        if paused {
            showSystemCursor()
            for v in views {
                v.active = false
                v.needsDisplay = true
            }
            for p in panels { p.orderOut(nil) }
            statusItem.button?.title = "💤"
        } else {
            buildPanels()
            hideSystemCursor()
            lastTick = CACurrentMediaTime()
            statusItem.button?.title = "🐱"
        }
        rebuildMenu()
    }

    @objc func selectCoat(_ sender: NSMenuItem) {
        coatIndex = sender.tag
        brain.coat = Coats.all[coatIndex]
        UserDefaults.standard.set(coatIndex, forKey: "coatIndex")
        rebuildMenu()
    }

    @objc func selectSize(_ sender: NSMenuItem) {
        sizeIndex = sender.tag
        let base = Sizes.all[sizeIndex].scale
        brain.sizeScale = themePack == nil ? base : base * themeScale
        UserDefaults.standard.set(sizeIndex, forKey: "sizeIndex")
        rebuildMenu()
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }

    // MARK: 信号兜底：被 kill 时也要恢复系统指针

    func installSignalHandlers() {
        for sig in [SIGTERM, SIGINT, SIGHUP] {
            signal(sig, SIG_IGN)
            let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            src.setEventHandler {
                showSystemCursor()
                exit(0)
            }
            src.resume()
            sigSources.append(src)
        }
    }
}

// MARK: - 命令行入口

let cliArgs = CommandLine.arguments

func argValue(_ flag: String, _ index: Int = 1) -> String? {
    guard let i = cliArgs.firstIndex(of: flag), i + index < cliArgs.count else { return nil }
    return cliArgs[i + index]
}

if cliArgs.contains("--selftest") {
    runSelfTest()
    exit(0)
}
if let dir = argValue("--snapshot") {
    Snapshot.run(dir: dir)
    exit(0)
}
if let dir = argValue("--export-cat-pack") {
    Snapshot.exportCatPack(to: dir)
    exit(0)
}
if let dir = argValue("--pack-check") {
    exit(Snapshot.checkPack(dir: dir) ? 0 : 1)
}
if let dir = argValue("--preview-pack"), let out = argValue("--preview-pack", 2) {
    Snapshot.previewPack(dir: dir, out: out)
    exit(0)
}
if cliArgs.contains("--matte") || cliArgs.contains("--matte-dir") {
    exit(VisionMatte.runCLI(cliArgs))
}
if cliArgs.contains("--help") || cliArgs.contains("-h") {
    print("""
    MouseSkin · MeowCursor 命令行用法
      （无参数）                       启动桌面鼠标皮肤：会隐藏系统指针并接管绘制，菜单栏退出后恢复
      --theme <素材包目录> [--sound]   以指定素材包启动 GUI（同样会接管指针）
      --selftest                       运行内置自检
      --snapshot <目录>                渲染应用图标 / 封面等快照
      --export-cat-pack <目录>         导出内置矢量猫示例素材包
      --pack-check <目录>              校验素材包 manifest 与帧文件
      --preview-pack <目录> <输出png>  渲染素材包预览图
      --matte <输入> <输出> [--feather N]   单张图片人像抠图
      --matte-dir <目录> [--feather N]      批量抠图目录内 frame_XXX.png
    提示：命令行批处理模式（--matte* / --snapshot / --pack-check / --preview-pack 等）不会接管系统鼠标指针。
    """)
    exit(0)
}
// 防误触：未知的 --xxx 参数（如 --help 拼错或随手探测）直接报错退出，绝不静默落入 GUI 接管系统指针
let allowedGuiFlags: Set<String> = ["--theme", "--sound"]
if let bad = cliArgs.dropFirst().first(where: { $0.hasPrefix("--") && !allowedGuiFlags.contains($0) }) {
    FileHandle.standardError.write(Data("MeowCursor: 未知参数 \(bad)，已取消启动（避免误触发鼠标指针接管）。查看用法请运行 --help\n".utf8))
    exit(2)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
