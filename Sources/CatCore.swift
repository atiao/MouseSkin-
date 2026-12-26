import CoreGraphics
import Foundation

// MARK: - 数学小工具

func clamp(_ v: CGFloat, _ a: CGFloat = 0, _ b: CGFloat = 1) -> CGFloat { Swift.max(a, Swift.min(b, v)) }
func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
func smooth(_ t: CGFloat) -> CGFloat { let x = clamp(t); return x * x * (3 - 2 * x) }
func smoothstep(_ e0: CGFloat, _ e1: CGFloat, _ x: CGFloat) -> CGFloat {
    if e1 - e0 <= 0 { return x < e0 ? 0 : 1 }
    return smooth((x - e0) / (e1 - e0))
}
func easeInOut(_ t: CGFloat) -> CGFloat {
    let x = clamp(t)
    return x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2
}
func polar(_ angle: CGFloat, _ r: CGFloat) -> CGPoint { CGPoint(x: cos(angle) * r, y: sin(angle) * r) }
func rad(_ deg: CGFloat) -> CGFloat { deg * .pi / 180 }

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }
    var length: CGFloat { hypot(x, y) }
    func offset(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: x + dx, y: y + dy) }
}
func lerpPoint(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
    CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t))
}

// MARK: - 颜色

struct RGB {
    var r: CGFloat, g: CGFloat, b: CGFloat
    init(_ hex: UInt32) {
        r = CGFloat((hex >> 16) & 0xFF) / 255
        g = CGFloat((hex >> 8) & 0xFF) / 255
        b = CGFloat(hex & 0xFF) / 255
    }
    init(r: CGFloat, g: CGFloat, b: CGFloat) { self.r = r; self.g = g; self.b = b }
    func mix(_ o: RGB, _ t: CGFloat) -> RGB {
        let u = clamp(t)
        return RGB(r: r + (o.r - r) * u, g: g + (o.g - g) * u, b: b + (o.b - b) * u)
    }
    func cg(_ alpha: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: r, green: g, blue: b, alpha: clamp(alpha))
    }
}

// MARK: - 毛色设定

enum CoatPattern { case solid, tabby, cow }

struct Coat {
    let id: String
    let name: String
    let fur: RGB
    let shade: RGB
    let line: RGB        // 描边色
    let rim: RGB         // 背脊高光
    let belly: RGB       // 肚子 / 嘴套 / 白袜
    let whisker: RGB
    let stripe: RGB?
    let patch: RGB?
    let eyeLight: RGB
    let eyeDeep: RGB
    let pupil: RGB
    let earInner: RGB
    let nose: RGB
    let mouth: RGB
    let blush: RGB
    let pattern: CoatPattern
    let collar: RGB
    let bell: RGB
    let bellDeep: RGB
}

enum Coats {
    static let ink = Coat(
        id: "ink", name: "墨黑",
        fur: RGB(0x2E2C38), shade: RGB(0x1F1D29), line: RGB(0x121018), rim: RGB(0x77728E),
        belly: RGB(0x4A4759), whisker: RGB(0xF1ECE3), stripe: nil, patch: nil,
        eyeLight: RGB(0xFFD866), eyeDeep: RGB(0xD9952A), pupil: RGB(0x1B1410),
        earInner: RGB(0xC0839A), nose: RGB(0xF095A8), mouth: RGB(0xF4AABB), blush: RGB(0xFF8FA6),
        pattern: .solid, collar: RGB(0xE8556D), bell: RGB(0xFFD75E), bellDeep: RGB(0xE09A1F))

    static let orange = Coat(
        id: "orange", name: "橘猫",
        fur: RGB(0xF0913F), shade: RGB(0xDB792B), line: RGB(0x8C4816), rim: RGB(0xFFC98C),
        belly: RGB(0xFFF0D8), whisker: RGB(0xFFF7EA), stripe: RGB(0xC4601A), patch: nil,
        eyeLight: RGB(0xFFE9A6), eyeDeep: RGB(0xE3A62F), pupil: RGB(0x38200A),
        earInner: RGB(0xFFC3B5), nose: RGB(0xF0899A), mouth: RGB(0xB3593E), blush: RGB(0xFF7E8E),
        pattern: .tabby, collar: RGB(0x3FB3A6), bell: RGB(0xFFD75E), bellDeep: RGB(0xE09A1F))

    static let cow = Coat(
        id: "cow", name: "奶牛",
        fur: RGB(0xFAF7F2), shade: RGB(0xE2DCD3), line: RGB(0x2C2A33), rim: RGB(0xFFFFFF),
        belly: RGB(0xFFFFFF), whisker: RGB(0x6A6676), stripe: nil, patch: RGB(0x33313C),
        eyeLight: RGB(0xA9E4F5), eyeDeep: RGB(0x3F9DC4), pupil: RGB(0x1F232B),
        earInner: RGB(0xFFC0CE), nose: RGB(0xFF97AB), mouth: RGB(0x6B6472), blush: RGB(0xFF8FA6),
        pattern: .cow, collar: RGB(0x7C63E8), bell: RGB(0xFFD75E), bellDeep: RGB(0xE09A1F))

    static let cream = Coat(
        id: "cream", name: "奶油",
        fur: RGB(0xF6E2C3), shade: RGB(0xE4CBA4), line: RGB(0x8A6A4C), rim: RGB(0xFFF8ED),
        belly: RGB(0xFFF8EC), whisker: RGB(0xFFFBF2), stripe: RGB(0xE6C79B), patch: nil,
        eyeLight: RGB(0xFFE7A0), eyeDeep: RGB(0xC98F2E), pupil: RGB(0x3A2412),
        earInner: RGB(0xF9C3C8), nose: RGB(0xF4A0AC), mouth: RGB(0xA57B63), blush: RGB(0xFF9CAC),
        pattern: .tabby, collar: RGB(0x7C63E8), bell: RGB(0xFFD75E), bellDeep: RGB(0xE09A1F))

    static let all: [Coat] = [ink, orange, cow, cream]
}

struct SizeOption { let name: String; let scale: CGFloat }
enum Sizes {
    static let all: [SizeOption] = [
        SizeOption(name: "小", scale: 1.15),
        SizeOption(name: "中", scale: 1.55),
        SizeOption(name: "大", scale: 2.05),
    ]
}

// MARK: - 姿势

struct CatPose {
    var ground: CGPoint = .zero     // 猫脚下地面中心点（全局坐标，points）
    var scale: CGFloat = 1.55
    var facing: CGFloat = 1         // +1 朝右，-1 朝左
    var walkPhase: CGFloat = 0
    var gait: CGFloat = 0           // 0 站立 .. 1 奔跑
    var sit: CGFloat = 0            // 0 站立 .. 1 坐下
    var nap: CGFloat = 0            // 0 坐 .. 1 趴睡
    var swat: CGFloat = -1          // -1 未触发，否则 0..1 进度
    var roll: CGFloat = -1          // -1 未触发，否则 0..1 进度
    var dragging = false            // 按住拖动中（素材包可据此切到 drag 动画）
    var eyeOpen: CGFloat = 1        // 0 闭眼 .. 1 睁眼
    var happy: CGFloat = 0          // 0..1 眯眼笑
    var mouthOpen: CGFloat = 0      // 0..1 张嘴喵
    var look: CGPoint = .zero       // 瞳孔偏移 -1..1
    var earTwitch: CGFloat = 0      // -1..1 抖耳朵
    var breath: CGFloat = 0         // -1..1 呼吸
    var time: CGFloat = 0
    var coat: Coat = Coats.all[0]
}

// MARK: - 粒子

enum ParticleKind { case spark, heart, dust, ring }

struct Particle {
    var kind: ParticleKind
    var pos: CGPoint
    var vel: CGVector
    var age: CGFloat = 0
    var life: CGFloat = 0.5
    var size: CGFloat = 6
    var seed: CGFloat = 0
    var tint: RGB = RGB(0xFFFFFF)
}

// MARK: - 姿态几何（由 CatPose 推导骨架关键点，渲染与粒子共用）

struct Posture {
    var rump: CGPoint = .zero
    var rR: CGFloat = 12.4
    var chest: CGPoint = .zero
    var rC: CGFloat = 11.9
    var head: CGPoint = .zero
    var rH: CGFloat = 14.5
    var headTilt: CGFloat = 0
    var es: CGFloat = 0
    var en: CGFloat = 0
    var walkAmt: CGFloat = 0
    var bob: CGFloat = 0
    var lunge: CGFloat = 0

    var hipFN: CGPoint = .zero
    var hipFF: CGPoint = .zero
    var hipHN: CGPoint = .zero
    var hipHF: CGPoint = .zero

    var footFN: CGPoint = .zero
    var footFF: CGPoint = .zero
    var footHN: CGPoint = .zero
    var footHF: CGPoint = .zero

    var liftFN: CGFloat = 0
    var liftFF: CGFloat = 0
    var liftHN: CGFloat = 0
    var liftHF: CGFloat = 0

    var swatP: CGFloat = -1
    var swatPaw: CGPoint = .zero
    var swatShoulder: CGPoint = .zero
    var swatAngle: CGFloat = 0
    var swatRadius: CGFloat = 0

    var tailBase: CGPoint = .zero
}

enum PostureSolver {

    static func compute(_ p: CatPose) -> Posture {
        var g = Posture()
        let es = smooth(p.sit)
        let en = smooth(p.nap)
        g.es = es
        g.en = en
        let walkAmt = clamp(p.gait) * (1 - es) * (1 - en)
        g.walkAmt = walkAmt
        let bob = sin(p.walkPhase * 2) * 1.15 * walkAmt
        g.bob = bob

        var swatP: CGFloat = -1
        var lunge: CGFloat = 0
        if p.swat >= 0 {
            swatP = clamp(p.swat)
            lunge = sin(swatP * .pi) * 2.6
        }
        g.swatP = swatP
        g.lunge = lunge

        func bl(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGPoint {
            lerpPoint(lerpPoint(a, b, es), c, en)
        }

        let rump = bl(CGPoint(x: -13.0, y: 21.5), CGPoint(x: -7.0, y: 15.6), CGPoint(x: -12.0, y: 13.6)).offset(lunge, bob)
        let chest = bl(CGPoint(x: 11.0, y: 23.5), CGPoint(x: 3.5, y: 29.6), CGPoint(x: 8.0, y: 12.6)).offset(lunge, bob)
        let head = bl(CGPoint(x: 21.5, y: 41.0), CGPoint(x: 10.5, y: 45.0), CGPoint(x: 20.8, y: 14.2)).offset(lunge, bob * 0.85)

        let breath = p.breath * (1 - walkAmt)
        let rR = lerp(lerp(12.4, 14.6, es), 13.2, en) * (1 + 0.012 * breath)
        let rC = lerp(lerp(11.9, 11.2, es), 11.4, en) * (1 + 0.022 * breath)
        let rH = lerp(lerp(14.5, 14.5, es), 13.5, en)

        let headTilt = en * 0.20 + sin(p.walkPhase * 2 + 0.5) * 0.03 * walkAmt

        g.rump = rump; g.rR = rR
        g.chest = chest; g.rC = rC
        g.head = head; g.rH = rH
        g.headTilt = headTilt

        // 脚的基础落点（站立 / 坐 / 趴）
        let fnX = bl(CGPoint(x: 13.0, y: 0), CGPoint(x: 6.4, y: 0), CGPoint(x: 20.6, y: 0)).x
        let ffX = bl(CGPoint(x: 16.0, y: 0), CGPoint(x: 10.6, y: 0), CGPoint(x: 23.6, y: 0)).x
        let hnX = bl(CGPoint(x: -13.2, y: 0), CGPoint(x: 1.6, y: 0), CGPoint(x: -3.6, y: 0)).x
        let hfX = bl(CGPoint(x: -10.2, y: 0), CGPoint(x: 4.6, y: 0), CGPoint(x: -0.8, y: 0)).x

        let stride = 8.8 * walkAmt
        let liftH = 5.8 * walkAmt
        let ph = p.walkPhase

        let footFN = CGPoint(x: fnX + stride * sin(ph), y: max(0, cos(ph)) * liftH)
        let footFF = CGPoint(x: ffX + stride * sin(ph + .pi), y: max(0, cos(ph + .pi)) * liftH)
        let footHN = CGPoint(x: hnX + stride * sin(ph + .pi), y: max(0, cos(ph + .pi)) * liftH)
        let footHF = CGPoint(x: hfX + stride * sin(ph), y: max(0, cos(ph)) * liftH)

        g.footFN = footFN; g.footFF = footFF; g.footHN = footHN; g.footHF = footHF
        g.liftFN = footFN.y; g.liftFF = footFF.y; g.liftHN = footHN.y; g.liftHF = footHF.y

        let hipFN = CGPoint(x: chest.x + rC * 0.30, y: chest.y - rC * 0.42)
        let hipFF = hipFN.offset(2.6, 0.2)
        let hipHN = CGPoint(x: rump.x + rR * 0.22, y: rump.y - rR * 0.28)
        let hipHF = hipHN.offset(2.8, 0.3)
        g.hipFN = hipFN; g.hipFF = hipFF; g.hipHN = hipHN; g.hipHF = hipHF

        // 挥爪：从胸前抬起 → 向前下方快速拍出 → 收回
        let shoulder = CGPoint(x: chest.x + rC * 0.74, y: chest.y - rC * 0.12)
        g.swatShoulder = shoulder
        if swatP >= 0 {
            let rest = CGPoint(x: 13.0 + lunge, y: 0.4)
            let raiseA: CGFloat = 40, raiseR: CGFloat = 16.5
            let endA: CGFloat = -40, endR: CGFloat = 22.5
            let raised = shoulder + polar(rad(raiseA), raiseR)
            let endSlash = shoulder + polar(rad(endA), endR)
            let paw: CGPoint
            var sAngle: CGFloat = 0
            var sRad: CGFloat = 0
            if swatP < 0.22 {
                let t = smooth(swatP / 0.22)
                paw = lerpPoint(rest, raised, t)
                sAngle = rad(lerp(10, raiseA, t)); sRad = lerp(8, raiseR, t)
            } else if swatP < 0.64 {
                let t = easeInOut((swatP - 0.22) / 0.42)
                let a = lerp(raiseA, endA, t)
                let rr = lerp(raiseR, endR, t)
                paw = shoulder + polar(rad(a), rr)
                sAngle = rad(a); sRad = rr
            } else {
                let t = smooth((swatP - 0.64) / 0.36)
                paw = lerpPoint(endSlash, rest, t)
                sAngle = rad(lerp(endA, 10, t)); sRad = lerp(endR, 8, t)
            }
            g.swatPaw = paw
            g.swatAngle = sAngle
            g.swatRadius = sRad
        } else {
            g.swatPaw = footFN
        }

        g.tailBase = bl(
            CGPoint(x: -13.0 - 12.4 * 0.80, y: 21.5 + 12.4 * 0.20),
            CGPoint(x: -7.0 - 14.6 * 0.86, y: 15.6 - 14.6 * 0.80),
            CGPoint(x: -12.0 - 13.2 * 0.90, y: 13.6 - 13.2 * 0.74)
        ).offset(lunge, bob)

        return g
    }
}

// MARK: - 路径工具

func roundedTriangle(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, radius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    func cut(_ p: CGPoint, _ q: CGPoint) -> CGPoint {
        let d = q - p
        let l = d.length
        if l < 1e-4 { return p }
        return p + d * (min(radius, l * 0.45) / l)
    }
    let p0 = cut(a, b), p0b = cut(a, c)
    let p1 = cut(b, c), p1b = cut(b, a)
    let p2 = cut(c, a), p2b = cut(c, b)
    path.move(to: p0b)
    path.addLine(to: p0)
    path.addQuadCurve(to: p1b, control: a)
    path.addLine(to: p1)
    path.addQuadCurve(to: p2b, control: b)
    path.addLine(to: p2)
    path.addQuadCurve(to: p0b, control: c)
    path.closeSubpath()
    return path
}

func ellipsePath(center: CGPoint, rx: CGFloat, ry: CGFloat, rotation: CGFloat = 0) -> CGPath {
    let path = CGMutablePath()
    let t = CGAffineTransform(translationX: center.x, y: center.y).rotated(by: rotation)
    path.addEllipse(in: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2), transform: t)
    return path
}

/// 两个圆的外公切线 + 圆弧组成的「花生」轮廓
func balloonPath(c1: CGPoint, r1: CGFloat, c2: CGPoint, r2: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let d = (c2 - c1).length
    if d < abs(r1 - r2) + 0.05 {
        path.addEllipse(in: CGRect(x: c1.x - max(r1, r2), y: c1.y - max(r1, r2), width: max(r1, r2) * 2, height: max(r1, r2) * 2))
        return path
    }
    let phi = atan2(c2.y - c1.y, c2.x - c1.x)
    let theta = acos(clamp((r1 - r2) / d, -1, 1))
    // 切点
    let a1 = c1 + polar(phi + theta, r1)
    let b1 = c2 + polar(phi + theta, r2)
    let a2 = c1 + polar(phi - theta, r1)
    let b2 = c2 + polar(phi - theta, r2)
    path.move(to: a1)
    path.addArc(center: c1, radius: r1, startAngle: phi + theta, endAngle: phi - theta + 2 * .pi, clockwise: false)
    path.addLine(to: b2)
    path.addArc(center: c2, radius: r2, startAngle: phi - theta, endAngle: phi + theta, clockwise: false)
    path.closeSubpath()
    _ = (a2, b1)
    return path
}

func polylinePath(_ pts: [CGPoint]) -> CGPath {
    let path = CGMutablePath()
    guard let first = pts.first else { return path }
    path.move(to: first)
    for p in pts.dropFirst() { path.addLine(to: p) }
    return path
}
