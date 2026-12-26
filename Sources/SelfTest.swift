import Foundation
import CoreGraphics

/// `--selftest`：无界面脚本化模拟（不建窗口、不碰真实鼠标、不发声），
/// 验证跟随、坐下、趴睡、转身、挥爪、双击打滚、静音，以及素材包导出→加载→渲染闭环。
func runSelfTest() {
    let b = CatBrain()
    b.configure(coat: Coats.all[0], size: 1.55)
    let p = CGPoint(x: 500, y: 400)
    b.resetPosition(p)
    var sounds: [String] = []
    b.onSound = { name in sounds.append(name) }

    let dt: CGFloat = 1.0 / 120.0
    var failures = 0
    func check(_ cond: Bool, _ name: String, _ detail: String = "") {
        print("\(cond ? "PASS" : "FAIL")  \(name)\(detail.isEmpty ? "" : "  — \(detail)")")
        if !cond { failures += 1 }
    }
    func run(seconds: Double, pointer: CGPoint, down: Bool = false) {
        for _ in 0..<Int(seconds * 120) { b.update(dt: dt, pointer: pointer, down: down) }
    }

    // 1) 静止 1.4s → 坐下
    run(seconds: 1.4, pointer: p)
    check(b.sit > 0.6 && b.nap < 0.1, "静止后坐下", "sit=\(String(format: "%.2f", b.sit))")
    check(abs(b.pos.x + 12 * 1.55 - p.x) < 3 && abs(b.pos.y - (p.y - 1.55)) < 3,
          "猫停在指针旁（前爪对齐指针）", "pos=(\(String(format: "%.1f", b.pos.x)), \(String(format: "%.1f", b.pos.y)))")

    // 2) 继续静止到 12s → 趴睡
    run(seconds: 10.0, pointer: p)
    check(b.nap > 0.75, "长静止后趴睡", "nap=\(String(format: "%.2f", b.nap))")
    check(b.pose.eyeOpen < 0.15, "趴睡时闭眼", "eyeOpen=\(String(format: "%.2f", b.pose.eyeOpen))")

    // 3) 指针向右移动 240px（0.6s）→ 醒来、朝右、有步态
    var q = p
    for _ in 0..<72 {
        q.x += 3.3
        b.update(dt: dt, pointer: q, down: false)
    }
    check(b.facing > 0, "向右移动时朝右", "facing=\(b.facing)")
    check(b.sit < 0.45, "移动后醒来（不再坐）", "sit=\(String(format: "%.2f", b.sit))")
    check(b.walkPhase > 1.0, "走路循环在推进", "walkPhase=\(String(format: "%.1f", b.walkPhase))")
    run(seconds: 0.9, pointer: q)
    let lag = hypot(b.pos.x - (q.x - 12 * 1.55), b.pos.y - (q.y - 1.55))
    check(lag < 6, "停下后 0.9s 内追到指针", "lag=\(String(format: "%.1f", lag))")

    // 4) 指针移到左侧 300px → 转身朝左
    for i in 0..<60 {
        let px = q.x - CGFloat(i + 1) * 5
        b.update(dt: dt, pointer: CGPoint(x: px, y: q.y), down: false)
    }
    q.x -= 300
    check(b.facing < 0, "向左移动时转身朝左", "facing=\(b.facing)")
    run(seconds: 1.0, pointer: q)
    check(abs(b.pos.x - (q.x + 12 * 1.55)) < 6, "朝左时前爪仍对齐指针", "pos.x=\(String(format: "%.1f", b.pos.x))")

    // 5) 单击 → 挥爪 + 星火粒子 + click 事件（无接收方时完全静音）
    sounds.removeAll()
    b.update(dt: dt, pointer: q, down: true)
    check(b.swatT >= 0 && b.swatT < 0.1, "单击触发挥爪", "swatT=\(String(format: "%.2f", b.swatT))")
    run(seconds: 0.30, pointer: q, down: false)
    check(b.particles.contains { $0.kind == .spark }, "挥爪命中产生星火粒子", "particles=\(b.particles.count)")
    check(sounds == ["click"], "单击只派发 click 事件", "sounds=\(sounds)")
    run(seconds: 0.30, pointer: q)
    check(b.swatT < 0, "挥爪 0.44s 后收势", "swatT=\(b.swatT)")

    // 6) 双击 → 打滚 + 爱心 + roll 事件
    sounds.removeAll()
    run(seconds: 0.6, pointer: q)
    b.update(dt: dt, pointer: q, down: true)     // 第一次点击
    b.update(dt: dt, pointer: q, down: false)
    run(seconds: 0.08, pointer: q)
    b.update(dt: dt, pointer: q, down: true)     // 第二次点击 → 打滚
    check(b.rollT >= 0 && b.swatT < 0, "双击触发打滚", "rollT=\(String(format: "%.2f", b.rollT))")
    run(seconds: 0.35, pointer: q, down: false)
    check(b.particles.contains { $0.kind == .heart }, "打滚冒出爱心粒子", "particles=\(b.particles.count)")
    check(sounds.contains("roll"), "双击派发 roll 事件", "sounds=\(sounds)")
    run(seconds: 0.6, pointer: q)
    check(b.rollT < 0, "打滚 0.74s 后结束", "rollT=\(b.rollT)")

    // 7) 默认静音：onSound 为 nil 时点击不应崩溃、也无任何音频模块
    let silent = CatBrain()
    silent.configure(coat: Coats.all[0], size: 1.55)
    silent.resetPosition(p)
    silent.update(dt: dt, pointer: p, down: true)
    for _ in 0..<40 { silent.update(dt: dt, pointer: p, down: false) }
    check(silent.onSound == nil, "默认不注册发声回调（静音）")

    // 8) 数值健康
    let finite = [b.pos.x, b.pos.y, b.sit, b.nap, b.gait, b.pose.eyeOpen].allSatisfy { $0.isFinite }
    check(finite, "姿态数值均为有限值")

    // 9) 素材包闭环：导出矢量猫 → 重新加载 → 选帧绘制
    let tmp = NSTemporaryDirectory() + "meow_pack_selftest"
    try? FileManager.default.removeItem(atPath: tmp)
    Snapshot.exportCatPack(to: tmp)
    do {
        let pack = try ThemeLoader.loadPack(from: URL(fileURLWithPath: tmp))
        let expected = ["idle": 4, "walk": 8, "click": 5, "roll": 5, "nap": 2]
        let countsOK = expected.allSatisfy { pack.frames[$0.key]?.count == $0.value }
        check(countsOK && pack.frameCount == 24, "素材包导出后可加载（24 帧 / 5 组动画）", "frames=\(pack.frameCount)")
        let renderer = SpriteRenderer(pack: pack)
        var pose = CatPose()
        pose.ground = CGPoint(x: 100, y: 100)
        var rendered = false
        if let ctx = CGContext(data: nil, width: 240, height: 200, bitsPerComponent: 8, bytesPerRow: 0,
                               space: CGColorSpace(name: CGColorSpace.sRGB)!,
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
            renderer.draw(ctx: ctx, pose: pose, particles: [], origin: .zero)
            pose.gait = 1; pose.walkPhase = 2.0
            renderer.draw(ctx: ctx, pose: pose, particles: [], origin: .zero)
            pose.swat = 0.5
            renderer.draw(ctx: ctx, pose: pose, particles: [], origin: .zero)
            rendered = ctx.makeImage() != nil
        }
        check(rendered, "素材包渲染器可按状态选帧绘制")
        check(pack.follow.x == 12 && pack.follow.y == 1 && pack.mirror && !pack.particles,
              "素材包参数解析正确（follow / mirror / particles）")
    } catch {
        check(false, "素材包导出后可加载", "\(error)")
    }
    try? FileManager.default.removeItem(atPath: tmp)

    print(failures == 0 ? "\n全部自检通过 ✅" : "\n有 \(failures) 项未通过 ❌")
    exit(failures == 0 ? 0 : 1)
}
