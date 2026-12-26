import CoreGraphics
import Foundation

/// 小猫的“大脑”：跟随指针、走跑、坐下、打盹、挥爪、打滚，以及粒子特效
final class CatBrain {
    var pose = CatPose()
    var particles: [Particle] = []

    var pos = CGPoint.zero            // 猫脚下中心点（全局坐标）
    var vel = CGPoint.zero
    var pointer = CGPoint.zero
    var hasPointer = false
    var facing: CGFloat = 1
    var walkPhase: CGFloat = 0
    var gait: CGFloat = 0
    var sit: CGFloat = 0
    var nap: CGFloat = 0
    var swatT: CGFloat = -1
    var rollT: CGFloat = -1
    var idleTime: CGFloat = 0
    var time: CGFloat = 0
    var sizeScale: CGFloat = 1.55
    var coat: Coat = Coats.all[0]
    var onSound: ((String) -> Void)?    // 事件名："click"（单击/挥爪命中）、"roll"（双击打滚）；默认无人接收即全程静音
    var particlesEnabled = true         // 矢量猫自带的星火 / 爱心 / 尘土粒子（素材包默认关闭）
    var anchorX: CGFloat = 12           // 锚点相对指针的偏移（本地单位 × facing）：默认前爪对齐指针
    var anchorY: CGFloat = 1

    private var lastDown = false
    private var lastClickAt: CGFloat = -100
    private var lastSoundAt: [String: CGFloat] = [:]
    private var lastPointer = CGPoint.zero
    private var swatHitDone = false
    private var happyAfter: CGFloat = 0
    private var eyeOpen: CGFloat = 1
    private var blinkT: CGFloat = -1
    private var nextBlink: CGFloat = 2.5
    private var earT: CGFloat = -1
    private var earSign: CGFloat = 1
    private var nextEar: CGFloat = 2.2
    private var heartTimer: CGFloat = 0
    private var dustTimer: CGFloat = 0
    private var rngState: UInt64 = 0x9E3779B97F4A7C15

    init() {
        var t = DispatchTime.now().uptimeNanoseconds
        t ^= t >> 33; t = t &* 0xff51afd7ed558ccd; t ^= t >> 33
        rngState = t | 1
    }

    // MARK: - 配置

    func configure(coat: Coat, size: CGFloat) {
        self.coat = coat
        self.sizeScale = size
    }

    func resetPosition(_ p: CGPoint) {
        pointer = p
        lastPointer = p
        let hot = CGPoint(x: anchorX * facing * sizeScale, y: anchorY * sizeScale)
        pos = CGPoint(x: p.x - hot.x, y: p.y - hot.y)
        vel = .zero
        hasPointer = true
        pose.ground = pos
        pose.scale = sizeScale
        pose.coat = coat
    }

    // MARK: - 随机数（固定 LCG，跨平台一致）

    private func rnd() -> CGFloat {
        rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((rngState >> 33) & 0xFFFFFF) / CGFloat(0xFFFFFF)
    }
    private func rnd(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * rnd() }

    // MARK: - 每帧更新

    func update(dt rawDt: CGFloat, pointer: CGPoint, down: Bool) {
        let dt = min(max(rawDt, 0.0005), 0.05)
        time += dt
        self.pointer = pointer
        if !hasPointer {
            resetPosition(pointer)
            return
        }

        let moved = hypot(pointer.x - lastPointer.x, pointer.y - lastPointer.y)
        lastPointer = pointer
        if moved > 0.35 { idleTime = 0 } else { idleTime += dt }

        // ---- 点击：单击挥爪，双击打滚 ----
        let downEdge = down && !lastDown
        lastDown = down
        if downEdge {
            idleTime = 0
            if time - lastClickAt < 0.32 {
                lastClickAt = -100
                if rollT < 0 {
                    rollT = 0
                    swatT = -1
                    happyAfter = 1.0
                    heartTimer = 0
                    emit("roll")
                }
            } else {
                lastClickAt = time
                if rollT < 0 {
                    swatT = 0
                    swatHitDone = false
                    let dx = pointer.x - pos.x
                    if abs(dx) > 5 * sizeScale { facing = dx > 0 ? 1 : -1 }
                    emit("click")
                }
            }
        }

        // ---- 弹簧跟随 ----
        let hot = CGPoint(x: anchorX * facing * sizeScale, y: anchorY * sizeScale)
        let target = CGPoint(x: pointer.x - hot.x, y: pointer.y - hot.y)
        let k: CGFloat = 240
        let damp: CGFloat = 22
        let busy = rollT >= 0 || swatT >= 0
        var ax = (target.x - pos.x) * k - vel.x * damp
        var ay = (target.y - pos.y) * k - vel.y * damp
        if busy { ax *= 0.3; ay *= 0.3 }
        vel.x += ax * dt
        vel.y += ay * dt
        let maxS = (down ? 5200 : 3600) * sizeScale
        let sp = hypot(vel.x, vel.y)
        if sp > maxS { vel.x *= maxS / sp; vel.y *= maxS / sp }
        pos.x += vel.x * dt
        pos.y += vel.y * dt
        let rem = hypot(target.x - pos.x, target.y - pos.y)
        if rem < 0.35 && sp < 6 { pos = target; vel = .zero }

        // ---- 挥爪 / 打滚进度 ----
        if swatT >= 0 {
            swatT += dt / 0.44
            if !swatHitDone && swatT >= 0.52 {
                swatHitDone = true
                spawnSwatBurst()
            }
            if swatT >= 1 { swatT = -1 }
        }
        if rollT >= 0 {
            rollT += dt / 0.74
            heartTimer -= dt
            if heartTimer <= 0 && rollT < 0.82 {
                heartTimer = 0.11
                spawnHeart()
            }
            if rollT >= 1 { rollT = -1 }
        }

        // ---- 步态 ----
        let grounded = rollT < 0 && swatT < 0
        let spRel = hypot(vel.x, vel.y) / sizeScale
        let gaitTarget: CGFloat = grounded ? smoothstep(16, 105, spRel) : 0
        gait += (gaitTarget - gait) * (1 - exp(-dt * 9))
        walkPhase += dt * .pi * spRel / 40.0
        if walkPhase > 6283 { walkPhase -= 6283 }

        // ---- 朝向（带滞回，避免抖动） ----
        if swatT < 0 && rollT < 0 {
            let dx = pointer.x - pos.x
            let th = 13 * sizeScale
            if dx > th && facing < 0 { facing = 1 }
            else if dx < -th && facing > 0 { facing = -1 }
        }

        // ---- 坐下 / 趴睡 ----
        let calm = idleTime > 0.85 && spRel < 28 && swatT < 0 && rollT < 0
        let sitTarget: CGFloat = calm ? 1 : 0
        sit += (sitTarget - sit) * (1 - exp(-dt * (sitTarget > sit ? 7.5 : 14)))
        let napTarget: CGFloat = (calm && idleTime > 9.0) ? 1 : 0
        nap += (napTarget - nap) * (1 - exp(-dt * (napTarget > nap ? 3.0 : 10)))

        // ---- 眨眼 / 眼睛 ----
        nextBlink -= dt
        if blinkT >= 0 {
            blinkT += dt / 0.17
            if blinkT >= 1 { blinkT = -1 }
        } else if nextBlink <= 0 && nap < 0.5 {
            blinkT = 0
            nextBlink = 2.0 + rnd() * 3.6
        }
        let blinkFactor: CGFloat = blinkT >= 0 ? abs(cos(blinkT * .pi)) : 1
        var eyeTarget: CGFloat = blinkFactor
        if nap > 0.55 { eyeTarget = 0 }
        eyeOpen += (eyeTarget - eyeOpen) * (1 - exp(-dt * 22))
        if eyeOpen < 0.03 { eyeOpen = 0 }

        happyAfter = max(0, happyAfter - dt * 1.1)
        let happy: CGFloat = rollT >= 0 ? ((rollT > 0.12 && rollT < 0.85) ? 1 : 0) : min(1, happyAfter * 1.4)

        // ---- 耳朵 ----
        nextEar -= dt
        if earT >= 0 {
            earT += dt / 0.32
            if earT >= 1 { earT = -1 }
        } else if nextEar <= 0 {
            earT = 0
            earSign = rnd() < 0.5 ? -1 : 1
            nextEar = 2.6 + rnd() * 5.0
        }
        let earVal: CGFloat = earT >= 0 ? sin(earT * .pi) * sin(earT * .pi * 2) * earSign : 0

        // ---- 视线 ----
        var lx = clamp(vel.x * facing / (420 * sizeScale), -1, 1) * 0.95
        var ly = clamp(-vel.y / (420 * sizeScale), -1, 1) * 0.55
        if spRel < 20 {
            lx = 0.35 + 0.25 * sin(time * 0.7)
            if sit > 0.5 && nap < 0.5 { ly = -0.55 }
            else if swatT >= 0 { ly = -0.15 }
            else { ly = -0.15 }
        } else if swatT >= 0 {
            ly = -0.2
        }
        if nap > 0.3 { ly = -0.5 }
        if rollT >= 0 { lx = 0; ly = 0.4 }

        // ---- 张嘴 ----
        var mouth: CGFloat = 0
        if swatT >= 0.22 && swatT <= 0.72 { mouth = sin((swatT - 0.22) / 0.5 * .pi) }
        if rollT >= 0 && rollT < 0.9 { mouth = max(mouth, sin(rollT * .pi)) }

        // ---- 奔跑尘土 ----
        if spRel > 240 && gait > 0.75 {
            dustTimer -= dt
            if dustTimer <= 0 {
                dustTimer = 0.06
                spawnDust()
            }
        }

        // ---- 粒子 ----
        for i in particles.indices {
            particles[i].age += dt
            let drag = exp(-dt * (particles[i].kind == .heart ? 1.6 : 2.2))
            particles[i].vel.dx *= drag
            particles[i].vel.dy *= drag
            particles[i].pos.x += particles[i].vel.dx * dt
            particles[i].pos.y += particles[i].vel.dy * dt
            if particles[i].kind == .heart {
                particles[i].pos.x += sin(particles[i].age * 6 + particles[i].seed) * 26 * sizeScale * dt
            }
        }
        particles.removeAll { $0.age >= $0.life }
        if particles.count > 80 { particles.removeFirst(particles.count - 80) }

        // ---- 写入姿势 ----
        let breath = sin(time * (nap > 0.5 ? 1.5 : 2.4)) * (0.45 + 0.55 * sit)
        pose.ground = pos
        pose.dragging = down && spRel > 90
        pose.scale = sizeScale
        pose.facing = facing
        pose.walkPhase = walkPhase
        pose.gait = gait
        pose.sit = sit
        pose.nap = nap
        pose.swat = swatT
        pose.roll = rollT
        pose.eyeOpen = eyeOpen
        pose.happy = happy
        pose.mouthOpen = mouth
        pose.look = CGPoint(x: lx, y: ly)
        pose.earTwitch = earVal
        pose.breath = breath
        pose.time = time
        pose.coat = coat
    }

    // MARK: - 粒子生成

    private func spawnSwatBurst() {
        guard particlesEnabled else { return }
        let s = sizeScale
        let base = CGPoint(x: pos.x + 31 * facing * s, y: pos.y + 8 * s)
        for i in 0..<5 {
            let ang = rnd(0, 2 * .pi)
            let sp = rnd(70, 190) * s
            particles.append(Particle(
                kind: .spark,
                pos: base.offset(rnd(-8, 8) * s, rnd(-8, 8) * s),
                vel: CGVector(dx: cos(ang) * sp, dy: sin(ang) * sp),
                age: 0, life: rnd(0.28, 0.42), size: rnd(5.0, 8.5) * s,
                seed: rnd(0, 1.5),
                tint: i % 2 == 0 ? RGB(0xFFD75E) : RGB(0xFFFFFF)))
        }
        particles.append(Particle(kind: .ring, pos: base, vel: .zero, age: 0, life: 0.32,
                                  size: 13 * s, seed: 0, tint: RGB(0xFFFFFF)))
    }

    private func spawnHeart() {
        guard particlesEnabled else { return }
        let s = sizeScale
        let tints = [RGB(0xFF7FA8), RGB(0xFF9EBC), RGB(0xE8556D), RGB(0xFFB3C9)]
        let x = pos.x + rnd(-22, 26) * s
        let y = pos.y + rnd(36, 56) * s
        particles.append(Particle(
            kind: .heart, pos: CGPoint(x: x, y: y),
            vel: CGVector(dx: rnd(-18, 18) * s, dy: rnd(42, 78) * s),
            age: 0, life: rnd(0.75, 1.05), size: rnd(5.5, 8.5) * s,
            seed: rnd(0, 10), tint: tints[Int(rnd(0, 3.99))]))
    }

    private func spawnDust() {
        guard particlesEnabled else { return }
        let s = sizeScale
        let x = CGPoint(x: pos.x - 15 * facing * s + rnd(-3, 3) * s, y: pos.y + rnd(1, 3) * s)
        particles.append(Particle(
            kind: .dust, pos: x,
            vel: CGVector(dx: -facing * rnd(20, 55) * s, dy: rnd(6, 22) * s),
            age: 0, life: rnd(0.32, 0.5), size: rnd(2.4, 4.2) * s,
            seed: rnd(0, 10), tint: RGB(0xFFFFFF)))
    }

    private func emit(_ name: String) {
        // 简单限流，只在有接收方（素材包 + --sound）时才发声；内置矢量猫不注册 onSound，保持静音
        let minGap: CGFloat = name == "roll" ? 0.05 : 0.12
        if time - (lastSoundAt[name] ?? -100) < minGap { return }
        lastSoundAt[name] = time
        onSound?(name)
    }
}
