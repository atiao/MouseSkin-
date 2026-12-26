import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// `--snapshot <dir>`：离屏渲染姿势对照表与应用图标，用于调参与预览
enum Snapshot {

    static func run(dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        renderSheet(dir: dir)
        renderIcon(dir: dir)
        print("snapshot written to \(dir)")
    }

    static func makeContext(w: Int, h: Int) -> CGContext? {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        return CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                         space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    }

    static func savePNG(_ ctx: CGContext, to path: String) {
        guard let img = ctx.makeImage() else { return }
        let url = URL(fileURLWithPath: path) as CFURL
        guard let dest = CGImageDestinationCreateWithURL(url, UTType.png.identifier as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(dest, img, nil)
        CGImageDestinationFinalize(dest)
    }

    // MARK: - 姿势对照表

    static func renderSheet(dir: String) {
        let cols = 6
        let cw: CGFloat = 236
        let ch: CGFloat = 252
        let W = Int(CGFloat(cols) * cw)
        let H = Int(CGFloat(3) * ch + 8)
        guard let ctx = makeContext(w: W, h: H) else { return }
        let wf = CGFloat(W), hf = CGFloat(H)

        // 背景（暖米色桌面感）
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let bgGrad = CGGradient(colorsSpace: cs,
                                colors: [CGColor(srgbRed: 0.965, green: 0.949, blue: 0.933, alpha: 1),
                                         CGColor(srgbRed: 0.925, green: 0.902, blue: 0.925, alpha: 1)] as CFArray,
                                locations: [0, 1])!
        ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: hf), end: CGPoint(x: wf, y: 0), options: [])

        let prev = NSGraphicsContext.current
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

        // 网格
        ctx.setStrokeColor(CGColor(srgbRed: 0.6, green: 0.55, blue: 0.65, alpha: 0.12))
        ctx.setLineWidth(1)
        for c in 0...cols {
            ctx.move(to: CGPoint(x: CGFloat(c) * cw, y: 0))
            ctx.addLine(to: CGPoint(x: CGFloat(c) * cw, y: hf))
        }
        for r in 0...3 {
            let y = hf - CGFloat(r) * ch
            ctx.move(to: CGPoint(x: 0, y: y))
            ctx.addLine(to: CGPoint(x: wf, y: y))
        }
        ctx.strokePath()

        func cellGround(_ col: Int, _ row: Int) -> CGPoint {
            let x = CGFloat(col) * cw + cw / 2
            let yBottom = hf - CGFloat(row + 1) * ch
            return CGPoint(x: x, y: yBottom + 62)
        }

        var items: [(Int, Int, String, CatPose, [Particle])] = []
        func add(_ col: Int, _ row: Int, _ label: String, _ pose: CatPose, _ particles: [Particle] = []) {
            var p = pose
            p.ground = cellGround(col, row)
            items.append((col, row, label, p, particles))
        }
        func base(_ coat: Coat, scale: CGFloat = 1.5) -> CatPose {
            var p = CatPose()
            p.coat = coat
            p.scale = scale
            p.time = 0.7
            return p
        }

        // 第 1 行：四种毛色坐姿 + 打盹 + 站立
        for (i, coat) in Coats.all.enumerated() {
            var p = base(coat)
            p.sit = 1; p.eyeOpen = 1; p.look = CGPoint(x: 0.3, y: -0.5); p.time = 0.6 + CGFloat(i) * 0.4
            add(i, 0, "\(coat.name) · 坐姿", p)
        }
        var napPose = base(Coats.ink)
        napPose.sit = 1; napPose.nap = 1; napPose.eyeOpen = 0; napPose.look = CGPoint(x: 0, y: -0.5); napPose.time = 1.05
        add(4, 0, "打盹 Zzz", napPose)
        var standPose = base(Coats.ink)
        standPose.time = 0.5
        add(5, 0, "站立", standPose)

        // 第 2 行：走路循环
        for i in 0..<6 {
            var p = base(Coats.ink)
            p.gait = 1
            p.walkPhase = CGFloat(i) * .pi / 3
            p.time = 0.4 + CGFloat(i) * 0.1
            p.eyeOpen = 1
            add(i, 1, "走路 · 相位 \(i)π/3", p)
        }

        // 第 3 行：挥爪 4 帧 + 打滚 2 帧
        for (i, sp) in [CGFloat(0.18), 0.40, 0.55, 0.82].enumerated() {
            var p = base(Coats.ink)
            p.swat = sp
            p.time = 0.3
            var ps: [Particle] = []
            if i == 2 {
                let g = cellGround(i, 2)
                let basePt = CGPoint(x: g.x + 36, y: g.y + 7)
                ps.append(Particle(kind: .ring, pos: basePt, vel: .zero, age: 0.10, life: 0.32, size: 19, tint: RGB(0xFFFFFF)))
                for (k, ang) in [0.4, 1.5, 2.7, 3.9, 5.2].enumerated() {
                    let r = 13 + CGFloat(k % 2) * 5
                    ps.append(Particle(kind: .spark,
                                       pos: CGPoint(x: basePt.x + cos(CGFloat(ang)) * r, y: basePt.y + sin(CGFloat(ang)) * r),
                                       vel: .zero, age: 0.12, life: 0.40,
                                       size: 7.5 + CGFloat(k % 2) * 1.8, seed: CGFloat(ang),
                                       tint: k % 2 == 0 ? RGB(0xFFD75E) : RGB(0xFFFFFF)))
                }
            }
            add(i, 2, ["挥爪 · 抬爪", "挥爪 · 下拍", "挥爪 · 命中", "挥爪 · 收势"][i], p, ps)
        }
        for (i, rp) in [CGFloat(0.25), 0.55].enumerated() {
            var p = base(Coats.ink)
            p.roll = rp
            p.happy = 1
            p.mouthOpen = 0.8
            p.time = 0.5
            var ps: [Particle] = []
            let g = cellGround(4 + i, 2)
            ps.append(Particle(kind: .heart, pos: CGPoint(x: g.x + 34, y: g.y + 86), vel: .zero, age: 0.22, life: 0.9, size: 10, seed: 1, tint: RGB(0xFF7FA8)))
            ps.append(Particle(kind: .heart, pos: CGPoint(x: g.x + 58, y: g.y + 104), vel: .zero, age: 0.42, life: 0.9, size: 8, seed: 2, tint: RGB(0xE8556D)))
            ps.append(Particle(kind: .heart, pos: CGPoint(x: g.x + 10, y: g.y + 110), vel: .zero, age: 0.60, life: 0.9, size: 6.5, seed: 3, tint: RGB(0xFF9EBC)))
            add(4 + i, 2, i == 0 ? "打滚 · 翻起来" : "打滚 · 爱心", p, ps)
        }

        // 先画猫（粒子在猫之后由 CatArt 自己处理，这里直接整组传入）
        for it in items {
            CatArt.draw(ctx: ctx, pose: it.3, particles: it.4)
        }
        // 再画标签
        let labelAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11.5, weight: .medium),
            .foregroundColor: NSColor(srgbRed: 0.40, green: 0.35, blue: 0.48, alpha: 1),
        ]
        for it in items {
            let s = NSAttributedString(string: it.2, attributes: labelAttrs)
            let sz = s.size()
            let x = CGFloat(it.0) * cw + (cw - sz.width) / 2
            let y = hf - CGFloat(it.1 + 1) * ch + 13
            s.draw(at: CGPoint(x: x, y: y))
        }
        NSGraphicsContext.current = prev
        savePNG(ctx, to: dir + "/cat_sheet.png")
    }

    // MARK: - 应用图标 1024

    static func renderIcon(dir: String) {
        let S = 1024
        guard let ctx = makeContext(w: S, h: S) else { return }
        let sf = CGFloat(S)
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let prev = NSGraphicsContext.current
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

        let inset: CGFloat = 56
        let rect = CGRect(x: inset, y: inset, width: sf - 2 * inset, height: sf - 2 * inset)
        let round = CGPath(roundedRect: rect, cornerWidth: 205, cornerHeight: 205, transform: nil)
        ctx.saveGState()
        ctx.addPath(round)
        ctx.clip()
        let bg = CGGradient(colorsSpace: cs,
                            colors: [RGB(0x8B76F4).cg(1), RGB(0xA98BFF).cg(1), RGB(0xFFB4D2).cg(1)] as CFArray,
                            locations: [0.0, 0.52, 1.0])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: rect.minX, y: rect.maxY), end: CGPoint(x: rect.maxX, y: rect.minY), options: [])

        // 左上柔光
        let glow = CGGradient(colorsSpace: cs,
                              colors: [CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.24),
                                       CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.0)] as CFArray,
                              locations: [0, 1])!
        ctx.drawLinearGradient(glow, start: CGPoint(x: rect.minX, y: rect.maxY),
                               end: CGPoint(x: rect.maxX, y: rect.minY - 120), options: [])
        // 地面柔和椭圆阴影
        ctx.setFillColor(CGColor(srgbRed: 0.25, green: 0.15, blue: 0.45, alpha: 0.12))
        ctx.fillEllipse(in: CGRect(x: 170, y: 196, width: 684, height: 150))

        // 装饰爱心
        func heart(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ col: RGB, _ a: CGFloat) {
            CatArt.heartShape(ctx, center: CGPoint(x: x, y: y), s: s, color: col.cg(a))
        }
        heart(800, 748, 40, RGB(0xFFFFFF), 0.88)
        heart(852, 636, 22, RGB(0xFF7FA8), 0.92)
        heart(236, 770, 20, RGB(0xFFD75E), 0.92)

        // 奶油猫坐姿
        var p = CatPose()
        p.coat = Coats.cream
        p.scale = 7.7
        p.ground = CGPoint(x: 512, y: 232)
        p.sit = 1
        p.eyeOpen = 1
        p.look = CGPoint(x: 0.25, y: -0.15)
        p.time = 0.9
        CatArt.draw(ctx: ctx, pose: p)

        ctx.restoreGState()
        NSGraphicsContext.current = prev
        savePNG(ctx, to: dir + "/icon_1024.png")
    }

    // MARK: - 导出素材包（把内置矢量猫烘焙成 PNG 帧 + manifest.json，作为素材包格式的参考实现）

    static let packCanvasW: CGFloat = 240
    static let packCanvasH: CGFloat = 200
    static let packHotspot = CGPoint(x: 120, y: 172)

    static func exportCatPack(to dir: String) {
        let fm = FileManager.default
        let root = URL(fileURLWithPath: dir)
        try? fm.createDirectory(at: root, withIntermediateDirectories: true)
        for sub in ["idle", "walk", "click", "roll", "nap"] {
            try? fm.removeItem(at: root.appendingPathComponent(sub))
        }

        let cw = packCanvasW, ch = packCanvasH
        let ground = CGPoint(x: packHotspot.x, y: ch - packHotspot.y)   // 画布坐标（y 向上）

        func renderFrame(_ rel: String, _ build: (inout CatPose) -> Void) {
            var p = CatPose()
            p.coat = Coats.all[0]
            p.scale = 1.55
            p.time = 0.7
            build(&p)
            p.ground = ground
            guard let ctx = makeContext(w: Int(cw * 2), h: Int(ch * 2)) else { return }
            ctx.scaleBy(x: 2, y: 2)
            let prev = NSGraphicsContext.current
            NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
            CatArt.draw(ctx: ctx, pose: p)
            NSGraphicsContext.current = prev
            let url = root.appendingPathComponent(rel)
            try? fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard let img = ctx.makeImage(),
                  let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
            CGImageDestinationAddImage(dest, img, nil)
            CGImageDestinationFinalize(dest)
        }

        // idle：坐姿待机 4 帧（呼吸 + 尾巴摆动）
        var idleFrames: [String] = []
        for i in 0..<4 {
            let name = String(format: "idle/%02d.png", i)
            renderFrame(name) { p in
                p.sit = 1; p.eyeOpen = 1; p.look = CGPoint(x: 0.3, y: -0.45)
                p.time = 0.15 + CGFloat(i) * 0.38
            }
            idleFrames.append(name)
        }
        // walk：走路循环 8 帧（帧序与步态相位一一对应；未提供 run 时奔跑自动回退到 walk）
        var walkFrames: [String] = []
        for i in 0..<8 {
            let name = String(format: "walk/%02d.png", i)
            renderFrame(name) { p in
                p.gait = 1; p.walkPhase = CGFloat(i) * .pi / 4
                p.eyeOpen = 1; p.look = CGPoint(x: 0.7, y: -0.1); p.time = 0.3 + CGFloat(i) * 0.04
            }
            walkFrames.append(name)
        }
        // click：挥爪 5 帧
        var clickFrames: [String] = []
        for (i, sp) in [CGFloat(0.12), 0.30, 0.46, 0.60, 0.84].enumerated() {
            let name = String(format: "click/%02d.png", i)
            renderFrame(name) { p in
                p.swat = sp; p.mouthOpen = 0.6; p.eyeOpen = 1
                p.look = CGPoint(x: 0.7, y: -0.25); p.time = 0.5
            }
            clickFrames.append(name)
        }
        // roll：打滚 5 帧
        var rollFrames: [String] = []
        for (i, rp) in [CGFloat(0.14), 0.30, 0.46, 0.62, 0.80].enumerated() {
            let name = String(format: "roll/%02d.png", i)
            renderFrame(name) { p in
                p.roll = rp; p.happy = 1; p.mouthOpen = 0.75; p.time = 0.5
            }
            rollFrames.append(name)
        }
        // nap：趴睡 2 帧（Zzz 位置错开）
        var napFrames: [String] = []
        for (i, tm) in [CGFloat(0.9), 1.55].enumerated() {
            let name = String(format: "nap/%02d.png", i)
            renderFrame(name) { p in
                p.sit = 1; p.nap = 1; p.eyeOpen = 0; p.look = CGPoint(x: 0, y: -0.5); p.time = tm
            }
            napFrames.append(name)
        }

        let manifest: [String: Any] = [
            "name": "墨黑小猫 · 内置矢量烘焙示例",
            "version": 1,
            "canvas": ["width": Double(cw), "height": Double(ch)],
            "hotspot": ["x": Double(packHotspot.x), "y": Double(packHotspot.y)],
            "scale": 1.0,
            "mirror": true,
            "particles": false,
            "follow": ["x": 12.0, "y": 1.0],
            "animations": [
                "idle": ["frames": idleFrames, "fps": 4.0, "loop": true],
                "walk": ["frames": walkFrames, "fps": 12.0, "loop": true],
                "click": ["frames": clickFrames, "fps": 11.0, "loop": false],
                "roll": ["frames": rollFrames, "fps": 9.0, "loop": false],
                "nap": ["frames": napFrames, "fps": 2.0, "loop": true],
            ],
            "sounds": [String: Any](),
        ]
        if let data = try? JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: root.appendingPathComponent("manifest.json"))
        }
        print("exported cat asset pack → \(dir)")
    }

    // MARK: - 素材包校验 `--pack-check <dir>`

    static func checkPack(dir: String) -> Bool {
        let url = URL(fileURLWithPath: dir)
        do {
            let pack = try ThemeLoader.loadPack(from: url)
            print("素材包校验通过 ✅  \(pack.name)")
            print("  目录：\(url.path)")
            print("  画布：\(Int(pack.manifest.canvas.width))×\(Int(pack.manifest.canvas.height))  热点：(\(pack.manifest.hotspot.x), \(pack.manifest.hotspot.y))  默认缩放：\(pack.scale)  镜像：\(pack.mirror)")
            print("  锚点跟随偏移：follow=(\(pack.follow.x), \(pack.follow.y))  内置粒子：\(pack.particles)")
            for key in pack.frames.keys.sorted() {
                let imgs = pack.frames[key] ?? []
                let spec = pack.manifest.animations[key]
                let size = imgs.first.map { "\($0.width)×\($0.height)px" } ?? "-"
                print("  动画 \(key)：\(imgs.count) 帧  首帧 \(size)  fps=\(spec?.fps ?? 10)  loop=\(spec?.loop ?? true)")
            }
            if pack.soundNames.isEmpty {
                print("  声音：无（静音素材包）")
            } else {
                for k in pack.soundNames {
                    let s = pack.manifest.sounds?[k]
                    print("  声音 \(k)：\(s?.file ?? "")  volume=\(s?.volume ?? 1.0)（需 --sound 才会播放）")
                }
            }
            return true
        } catch {
            print("素材包校验失败 ❌  \(error)")
            return false
        }
    }

    // MARK: - 素材包预览 `--preview-pack <dir> <out.png>`

    static func previewPack(dir: String, out: String) {
        let url = URL(fileURLWithPath: dir)
        guard let pack = try? ThemeLoader.loadPack(from: url) else {
            print("preview-pack: 无法加载素材包 \(dir)")
            return
        }
        let renderer = SpriteRenderer(pack: pack)
        let cellW: CGFloat = 240, cellH: CGFloat = 236
        let cols = 6, rows = 2
        let W = Int(cellW * CGFloat(cols)), H = Int(cellH * CGFloat(rows))
        guard let ctx = makeContext(w: W, h: H) else { return }
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let bg = CGGradient(colorsSpace: cs,
                            colors: [CGColor(srgbRed: 0.965, green: 0.949, blue: 0.933, alpha: 1),
                                     CGColor(srgbRed: 0.925, green: 0.902, blue: 0.925, alpha: 1)] as CFArray,
                            locations: [0, 1])!
        ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: CGFloat(H)), end: CGPoint(x: CGFloat(W), y: 0), options: [])
        let prev = NSGraphicsContext.current
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

        let states: [(String, (inout CatPose) -> Void)] = [
            ("idle 待机", { p in p.sit = 1; p.time = 0.2 }),
            ("nap 趴睡", { p in p.sit = 1; p.nap = 1; p.time = 0.5 }),
            ("walk 走路", { p in p.gait = 1; p.walkPhase = 0.0 }),
            ("walk 走路", { p in p.gait = 1; p.walkPhase = .pi * 0.5 }),
            ("walk 走路", { p in p.gait = 1; p.walkPhase = .pi }),
            ("walk 走路", { p in p.gait = 1; p.walkPhase = .pi * 1.5 }),
            ("click 挥爪", { p in p.swat = 0.30 }),
            ("click 挥爪", { p in p.swat = 0.46 }),
            ("click 挥爪", { p in p.swat = 0.60 }),
            ("roll 打滚", { p in p.roll = 0.30 }),
            ("roll 打滚", { p in p.roll = 0.62 }),
            ("朝左（镜像）", { p in p.sit = 1; p.facing = -1; p.time = 0.4 }),
        ]
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11.5, weight: .medium),
            .foregroundColor: NSColor(srgbRed: 0.40, green: 0.35, blue: 0.48, alpha: 1),
        ]
        for (i, st) in states.enumerated() {
            let col = i % cols, row = i / cols
            let x0 = CGFloat(col) * cellW
            let yBottom = CGFloat(H) - CGFloat(row + 1) * cellH
            var p = CatPose()
            p.scale = 1.0
            p.coat = Coats.all[0]
            p.time = 0.7
            st.1(&p)
            p.ground = CGPoint(x: x0 + cellW / 2, y: yBottom + 44)
            renderer.draw(ctx: ctx, pose: p, particles: [], origin: .zero)
            let s = NSAttributedString(string: st.0, attributes: attrs)
            let sz = s.size()
            s.draw(at: CGPoint(x: x0 + (cellW - sz.width) / 2, y: yBottom + 10))
        }
        NSGraphicsContext.current = prev
        savePNG(ctx, to: out)
        print("preview-pack → \(out)")
    }
}
