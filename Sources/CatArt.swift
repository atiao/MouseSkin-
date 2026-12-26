import AppKit
import CoreGraphics
import Foundation

/// 原创手绘风小猫渲染器：全部用 CoreGraphics 矢量绘制，逐帧由姿势参数驱动
enum CatArt {
    static let outline: CGFloat = 1.7

    // MARK: - 入口

    static func draw(ctx: CGContext, pose: CatPose, particles: [Particle] = [], origin: CGPoint = .zero) {
        let g = CGPoint(x: pose.ground.x - origin.x, y: pose.ground.y - origin.y)
        let geo = PostureSolver.compute(pose)

        // 尘土在猫身后
        drawParticles(ctx, particles: particles.filter { $0.kind == .dust }, origin: origin)

        ctx.saveGState()
        ctx.translateBy(x: g.x, y: g.y)
        // 影子（不随朝向 / 翻滚变换）
        drawShadow(ctx, g: .zero, pose: pose)

        ctx.scaleBy(x: pose.scale * pose.facing, y: pose.scale)
        if pose.roll >= 0 {
            let rp = clamp(pose.roll)
            let ang = -easeInOut(rp) * 2 * .pi
            let hop = sin(rp * .pi) * 15
            let pivot = CGPoint(x: 2, y: 26)
            ctx.translateBy(x: pivot.x, y: pivot.y + hop)
            ctx.rotate(by: ang)
            ctx.translateBy(x: -pivot.x, y: -pivot.y)
        }
        drawCatBody(ctx, geo: geo, pose: pose)
        ctx.restoreGState()

        drawZzz(ctx, geo: geo, pose: pose, g: g)
        drawParticles(ctx, particles: particles.filter { $0.kind != .dust }, origin: origin)
    }

    // MARK: - 影子

    static func drawShadow(_ ctx: CGContext, g: CGPoint, pose: CatPose) {
        let s = pose.scale
        let es = smooth(pose.sit), en = smooth(pose.nap)
        let rx = (23 + 8 * es + 7 * en) * s * (1 - 0.16 * pose.gait)
        let ry = (4.4 + 0.9 * en) * s
        var shrink: CGFloat = 1
        if pose.roll >= 0 { shrink = 1 - 0.22 * sin(clamp(pose.roll) * .pi) }
        let cx = g.x + 1.5 * pose.facing * s
        let cy = g.y + 1.0 * s
        ctx.saveGState()
        ctx.setFillColor(CGColor(srgbRed: 0.05, green: 0.04, blue: 0.1, alpha: 0.10))
        ctx.fillEllipse(in: CGRect(x: cx - rx * shrink, y: cy - ry, width: rx * 2 * shrink, height: ry * 2))
        ctx.setFillColor(CGColor(srgbRed: 0.05, green: 0.04, blue: 0.1, alpha: 0.09))
        ctx.fillEllipse(in: CGRect(x: cx - rx * 0.66 * shrink, y: cy - ry * 0.72, width: rx * 1.32 * shrink, height: ry * 1.44))
        ctx.restoreGState()
    }

    // MARK: - 身体

    static func drawCatBody(_ ctx: CGContext, geo: Posture, pose: CatPose) {
        let coat = pose.coat
        let line = coat.line.cg()
        let OUT = outline

        // 1. 尾巴（最底层）
        drawTail(ctx, geo: geo, pose: pose, coat: coat)

        // 2. 远侧腿
        drawLeg(ctx, hip: geo.hipHF, foot: geo.footHF, bend: 0.55 * geo.liftHF,
                tone: coat.shade, sock: coat.shade.mix(coat.belly, 0.42), coat: coat, lineW: 5.8)
        drawLeg(ctx, hip: geo.hipFF, foot: geo.footFF, bend: -0.42 * geo.liftFF,
                tone: coat.shade, sock: coat.shade.mix(coat.belly, 0.42), coat: coat, lineW: 5.8)

        // 3. 近侧后腿
        drawLeg(ctx, hip: geo.hipHN, foot: geo.footHN, bend: 0.55 * geo.liftHN,
                tone: coat.fur, sock: coat.fur.mix(coat.belly, 0.45), coat: coat, lineW: 6.0)

        // 4. 身体
        drawBody(ctx, geo: geo, pose: pose, coat: coat)

        // 5. 后腿大腿（坐姿时鼓出来）
        drawHaunch(ctx, geo: geo, pose: pose, coat: coat)

        // 6. 脑袋
        drawHead(ctx, geo: geo, pose: pose, coat: coat)

        // 7. 项圈 + 小铃铛
        drawCollar(ctx, geo: geo, pose: pose, coat: coat)

        // 8. 近侧前腿 / 挥爪
        if geo.swatP >= 0 {
            drawSwatArm(ctx, geo: geo, pose: pose, coat: coat)
        } else {
            var clipY: CGFloat? = nil
            if geo.en < 0.12 {
                clipY = geo.chest.y - geo.rC + 0.9
            }
            drawLeg(ctx, hip: geo.hipFN, foot: geo.footFN, bend: -0.42 * geo.liftFN,
                    tone: coat.fur, sock: coat.fur.mix(coat.belly, 0.45), coat: coat, lineW: 6.0, clipBelow: clipY)
        }
        _ = line
        _ = OUT
    }

    // MARK: - 尾巴

    static func tailPoints(_ geo: Posture, _ pose: CatPose) -> [CGPoint] {
        let es = geo.es, en = geo.en
        let a0 = lerp(lerp(130, 176, es), 182, en)
        let a1 = lerp(lerp(66, 148, es), 192, en)
        let amp = lerp(lerp(8, 20, es), 4, en) * (1 - geo.walkAmt * 0.35)
        let speed: CGFloat = 2.0 + geo.walkAmt * 4.5
        let sway = sin(pose.time * speed + pose.walkPhase * 0.5) * amp
        let stream = geo.walkAmt * 24
        let len: CGFloat = lerp(lerp(40, 37, es), 43, en)
        let N = 14
        var pts: [CGPoint] = []
        var pt = geo.tailBase
        for i in 0...N {
            let t = CGFloat(i) / CGFloat(N)
            var ang = lerp(a0, a1, smooth(t)) - stream * t * t + sway * t * t
            ang += sin(pose.time * 2.6 + t * 3.2) * 1.6 * t
            pts.append(pt)
            pt = pt + polar(rad(ang), len / CGFloat(N))
        }
        return pts
    }

    static func drawTail(_ ctx: CGContext, geo: Posture, pose: CatPose, coat: Coat) {
        let pts = tailPoints(geo, pose)
        let path = smoothCurve(pts)
        let line = coat.line.cg()
        let tw: CGFloat = 6.6

        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(tw + 2 * outline)
        ctx.strokePath()

        ctx.addPath(path)
        ctx.setStrokeColor(coat.fur.cg())
        ctx.setLineWidth(tw)
        ctx.strokePath()

        // 条纹（橘猫 / 奶油）
        if let stripe = coat.stripe, coat.pattern == .tabby {
            ctx.setStrokeColor(stripe.cg(0.95))
            ctx.setLineWidth(tw - 0.2)
            for i in 0..<(pts.count - 1) where (i % 4 == 1 || i % 4 == 2) {
                ctx.move(to: pts[i])
                ctx.addLine(to: pts[i + 1])
                ctx.strokePath()
            }
        }

        // 尾尖
        if let tip = pts.last {
            let tipTone: RGB
            if let patch = coat.patch, coat.pattern == .cow {
                tipTone = patch
            } else if let stripe = coat.stripe, coat.pattern == .tabby {
                tipTone = stripe
            } else {
                tipTone = coat.fur.mix(coat.belly, 0.55)
            }
            ctx.setFillColor(line)
            ctx.fillEllipse(in: CGRect(x: tip.x - tw / 2 - outline * 0.6, y: tip.y - tw / 2 - outline * 0.6,
                                       width: tw + outline * 1.2, height: tw + outline * 1.2))
            ctx.setFillColor(tipTone.cg())
            ctx.fillEllipse(in: CGRect(x: tip.x - tw / 2, y: tip.y - tw / 2, width: tw, height: tw))
        }
    }

    // MARK: - 腿

    static func drawLeg(_ ctx: CGContext, hip: CGPoint, foot: CGPoint, bend: CGFloat,
                        tone: RGB, sock: RGB, coat: Coat,
                        lineW: CGFloat = 5.8, pawW: CGFloat = 9.6, pawH: CGFloat = 7.2,
                        clipBelow: CGFloat? = nil) {
        ctx.saveGState()
        if let cy = clipBelow {
            ctx.clip(to: CGRect(x: -200, y: -300, width: 400, height: cy + 300))
        }
        let pawC = CGPoint(x: foot.x + 0.9, y: foot.y + pawH * 0.46)
        let path = CGMutablePath()
        path.move(to: hip)
        path.addQuadCurve(to: pawC, control: CGPoint(x: (hip.x + foot.x) * 0.5 + bend, y: (hip.y + pawC.y) * 0.5 + 0.3))

        let line = coat.line.cg()
        // 描边层
        ctx.addPath(path)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(lineW + 2 * outline)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.setFillColor(line)
        ctx.fillEllipse(in: CGRect(x: pawC.x - pawW / 2 - outline, y: pawC.y - pawH / 2 - outline,
                                   width: pawW + 2 * outline, height: pawH + 2 * outline))
        // 填充层
        ctx.addPath(path)
        ctx.setStrokeColor(tone.cg())
        ctx.setLineWidth(lineW)
        ctx.setStrokeColor(tone.cg())
        ctx.setStrokeColor(tone.cg())
        ctx.strokePath()
        ctx.setFillColor(sock.cg())
        ctx.fillEllipse(in: CGRect(x: pawC.x - pawW / 2, y: pawC.y - pawH / 2, width: pawW, height: pawH))
        // 脚趾缝
        ctx.setStrokeColor(coat.line.cg(0.32))
        ctx.setLineWidth(0.8)
        for dx in [-pawW * 0.17, pawW * 0.17] {
            ctx.move(to: CGPoint(x: pawC.x + dx, y: pawC.y + pawH * 0.04))
            ctx.addLine(to: CGPoint(x: pawC.x + dx, y: pawC.y - pawH * 0.36))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: - 身体

    static func drawBody(_ ctx: CGContext, geo: Posture, pose: CatPose, coat: Coat) {
        let line = coat.line.cg()
        let OUT = outline
        let body = balloonPath(c1: geo.rump, r1: geo.rR, c2: geo.chest, r2: geo.rC)

        // 描边
        ctx.addPath(body)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(OUT * 2)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        // 底色
        ctx.addPath(body)
        ctx.setFillColor(coat.fur.cg())
        ctx.fillPath()

        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()

        // 底部暗部
        let shadeGrad = CGGradient(colorsSpace: cs,
                                   colors: [coat.shade.cg(0.0), coat.shade.cg(0.72)] as CFArray,
                                   locations: [0.0, 1.0])!
        let topY = max(geo.chest.y + geo.rC, geo.rump.y + geo.rR)
        ctx.drawLinearGradient(shadeGrad,
                               start: CGPoint(x: 0, y: lerp(geo.rump.y, geo.chest.y, 0.5)),
                               end: CGPoint(x: 0, y: geo.rump.y - geo.rR * 1.05),
                               options: [])

        // 背部高光
        let rimGrad = CGGradient(colorsSpace: cs,
                                 colors: [coat.rim.cg(0.34), coat.rim.cg(0.0)] as CFArray,
                                 locations: [0.0, 1.0])!
        ctx.drawLinearGradient(rimGrad,
                               start: CGPoint(x: 0, y: topY + 1),
                               end: CGPoint(x: 0, y: topY - 7.5),
                               options: [])

        // 肚皮浅色
        let bellyPath = ellipsePath(center: CGPoint(x: geo.chest.x + 0.4, y: geo.chest.y - geo.rC * 0.46),
                                    rx: geo.rC * 0.70, ry: geo.rC * 0.46, rotation: -0.22)
        ctx.addPath(bellyPath)
        ctx.setFillColor(coat.belly.cg(coat.pattern == .cow ? 0.9 : 0.42))
        ctx.fillPath()

        // 花纹
        switch coat.pattern {
        case .tabby:
            if let stripe = coat.stripe {
                ctx.setStrokeColor(stripe.cg(0.92))
                ctx.setLineWidth(2.7)
                ctx.setLineCap(.round)
                for u in [0.16, 0.38, 0.60] as [CGFloat] {
                    let c = lerpPoint(geo.rump, geo.chest, u)
                    let r = lerp(geo.rR, geo.rC, u)
                    let top = CGPoint(x: c.x + 0.6, y: c.y + r * 0.98)
                    ctx.move(to: CGPoint(x: top.x + 1.4, y: top.y + 2.6))
                    ctx.addQuadCurve(to: CGPoint(x: top.x - 2.2, y: top.y - 6.6),
                                     control: CGPoint(x: top.x - 3.0, y: top.y - 0.4))
                    ctx.strokePath()
                }
                // 肩部一条
                let c2 = lerpPoint(geo.rump, geo.chest, 0.80)
                let r2 = lerp(geo.rR, geo.rC, 0.80)
                let top2 = CGPoint(x: c2.x + 0.3, y: c2.y + r2 * 0.96)
                ctx.move(to: CGPoint(x: top2.x + 1.2, y: top2.y + 2.2))
                ctx.addQuadCurve(to: CGPoint(x: top2.x - 2.4, y: top2.y - 5.6),
                                 control: CGPoint(x: top2.x - 3.0, y: top2.y - 0.2))
                ctx.strokePath()
            }
        case .cow:
            if let patch = coat.patch {
                ctx.setFillColor(patch.cg())
                ctx.addPath(ellipsePath(center: geo.rump + CGPoint(x: -0.8, y: 3.0),
                                        rx: geo.rR * 0.84, ry: geo.rR * 0.72, rotation: -0.18))
                ctx.fillPath()
                ctx.addPath(ellipsePath(center: geo.chest + CGPoint(x: -3.4, y: 5.8),
                                        rx: 6.2, ry: 4.8, rotation: 0.28))
                ctx.fillPath()
                ctx.addPath(ellipsePath(center: geo.rump + CGPoint(x: 5.2, y: -5.2),
                                        rx: 3.4, ry: 2.6, rotation: 0.3))
                ctx.fillPath()
            }
        case .solid:
            break
        }
        ctx.restoreGState()

        // 背脊柔光描边
        let hi = CGMutablePath()
        hi.move(to: CGPoint(x: geo.rump.x - geo.rR * 0.52, y: geo.rump.y + geo.rR * 0.78))
        hi.addQuadCurve(to: CGPoint(x: geo.chest.x + geo.rC * 0.25, y: geo.chest.y + geo.rC * 0.92),
                        control: CGPoint(x: lerp(geo.rump.x, geo.chest.x, 0.5), y: topY - 0.8))
        ctx.addPath(hi)
        ctx.setStrokeColor(coat.rim.cg(0.32))
        ctx.setLineWidth(1.5)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }

    // MARK: - 后腿大腿

    static func drawHaunch(_ ctx: CGContext, geo: Posture, pose: CatPose, coat: Coat) {
        let es = geo.es, en = geo.en
        let rx = lerp(geo.rR * 0.58, geo.rR * 0.96, es) * lerp(1.0, 0.92, en)
        let ry = lerp(geo.rR * 0.40, geo.rR * 0.84, es) * lerp(1.0, 0.86, en)
        let center = CGPoint(x: geo.rump.x + geo.rR * 0.12, y: geo.rump.y - geo.rR * 0.30)
        let path = ellipsePath(center: center, rx: rx, ry: ry, rotation: 0.16 * es)
        let line = coat.line.cg()

        ctx.addPath(path)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(outline * 2)
        ctx.strokePath()
        ctx.addPath(path)
        ctx.setFillColor(coat.fur.cg())
        ctx.fillPath()

        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let shadeGrad = CGGradient(colorsSpace: cs,
                                   colors: [coat.shade.cg(0.0), coat.shade.cg(0.65)] as CFArray,
                                   locations: [0.0, 1.0])!
        ctx.drawLinearGradient(shadeGrad,
                               start: CGPoint(x: center.x, y: center.y + ry * 0.25),
                               end: CGPoint(x: center.x, y: center.y - ry * 1.0),
                               options: [])
        if coat.pattern == .tabby, let stripe = coat.stripe {
            ctx.setStrokeColor(stripe.cg(0.85))
            ctx.setLineWidth(2.4)
            ctx.setLineCap(.round)
            for dx in [-rx * 0.35, rx * 0.12] as [CGFloat] {
                ctx.move(to: CGPoint(x: center.x + dx + 1.2, y: center.y + ry * 0.92))
                ctx.addQuadCurve(to: CGPoint(x: center.x + dx - 1.4, y: center.y + ry * 0.36),
                                 control: CGPoint(x: center.x + dx - 2.0, y: center.y + ry * 0.68))
                ctx.strokePath()
            }
        }
        if coat.pattern == .cow, let patch = coat.patch {
            ctx.setFillColor(patch.cg())
            ctx.addPath(ellipsePath(center: CGPoint(x: center.x - rx * 0.25, y: center.y + ry * 0.42),
                                    rx: rx * 0.55, ry: ry * 0.42, rotation: -0.2))
            ctx.fillPath()
        }
        ctx.restoreGState()
    }

    // MARK: - 项圈铃铛

    static func drawCollar(_ ctx: CGContext, geo: Posture, pose: CatPose, coat: Coat) {
        let line = coat.line.cg()
        ctx.saveGState()
        ctx.setAlpha(1 - 0.62 * clamp(geo.en))
        let p0 = CGPoint(x: geo.chest.x - geo.rC * 0.72, y: geo.chest.y + geo.rC * 0.30)
        let c = CGPoint(x: geo.chest.x + geo.rC * 0.20, y: geo.chest.y + geo.rC * 0.62)
        let p1 = CGPoint(x: geo.chest.x + geo.rC * 0.88, y: geo.chest.y + geo.rC * 0.28)
        let band = CGMutablePath()
        band.move(to: p0)
        band.addQuadCurve(to: p1, control: c)

        ctx.setLineCap(.round)
        ctx.addPath(band)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(4.0 + 2.4)
        ctx.strokePath()
        ctx.addPath(band)
        ctx.setStrokeColor(coat.collar.cg())
        ctx.setLineWidth(4.0)
        ctx.strokePath()
        // 项圈高光
        let bandHi = CGMutablePath()
        bandHi.move(to: CGPoint(x: p0.x + 2.2, y: p0.y + 1.4))
        bandHi.addQuadCurve(to: CGPoint(x: p1.x - 2.2, y: p1.y + 1.4),
                            control: CGPoint(x: c.x, y: c.y + 0.6))
        ctx.addPath(bandHi)
        ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.28))
        ctx.setLineWidth(1.1)
        ctx.strokePath()

        // 铃铛
        let u: CGFloat = 1 - 0.60
        let t: CGFloat = 0.60
        let bx = u * u * p0.x + 2 * u * t * c.x + t * t * p1.x
        let by = u * u * p0.y + 2 * u * t * c.y + t * t * p1.y - 2.3
        let br: CGFloat = 3.0
        let bellC = CGPoint(x: bx, y: by)

        ctx.setFillColor(line)
        ctx.fillEllipse(in: CGRect(x: bx - br - outline, y: by - br - outline,
                                   width: (br + outline) * 2, height: (br + outline) * 2))
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: bx - br, y: by - br, width: br * 2, height: br * 2))
        ctx.clip()
        let g = CGGradient(colorsSpace: cs,
                           colors: [coat.bell.cg(1), coat.bellDeep.cg(1)] as CFArray,
                           locations: [0.15, 1.0])!
        ctx.drawRadialGradient(g, startCenter: CGPoint(x: bx - 1.0, y: by + 1.2), startRadius: 0.2,
                               endCenter: CGPoint(x: bx, y: by), endRadius: br * 1.3,
                               options: [.drawsAfterEndLocation])
        ctx.restoreGState()
        // 铃铛缝与孔
        ctx.setStrokeColor(CGColor(srgbRed: 0.35, green: 0.2, blue: 0.02, alpha: 0.85))
        ctx.setLineWidth(0.9)
        ctx.move(to: CGPoint(x: bx, y: by - br * 0.12))
        ctx.addLine(to: CGPoint(x: bx, y: by - br))
        ctx.strokePath()
        ctx.setFillColor(CGColor(srgbRed: 0.3, green: 0.17, blue: 0.02, alpha: 0.9))
        ctx.fillEllipse(in: CGRect(x: bx - 0.95, y: by - br * 0.34, width: 1.9, height: 1.9))
        // 高光
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.85))
        ctx.fillEllipse(in: CGRect(x: bx - br * 0.62, y: by + br * 0.16, width: 1.6, height: 1.6))
        _ = bellC
        ctx.restoreGState()
    }

    // MARK: - 脑袋

    static func drawHead(_ ctx: CGContext, geo: Posture, pose: CatPose, coat: Coat) {
        let line = coat.line.cg()
        let R = geo.rH
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!

        ctx.saveGState()
        ctx.translateBy(x: geo.head.x, y: geo.head.y)
        ctx.rotate(by: geo.headTilt)

        // ---- 耳朵 ----
        func earTriangle(_ b0: CGFloat, _ b1: CGFloat, _ tipDeg: CGFloat, _ tipR: CGFloat)
            -> (CGPoint, CGPoint, CGPoint) {
            let a = polar(rad(b0), R * 0.96)
            let b = polar(rad(b1), R * 0.96)
            let t = polar(rad(tipDeg), R * tipR)
            return (a, t, b)
        }
        func drawEar(_ pts: (CGPoint, CGPoint, CGPoint), fill: RGB, twitch: CGFloat, pivot: CGPoint) {
            let tr = twitch * 0.15
            func rot(_ p: CGPoint) -> CGPoint {
                let d = p - pivot
                return CGPoint(x: pivot.x + d.x * cos(tr) - d.y * sin(tr),
                               y: pivot.y + d.x * sin(tr) + d.y * cos(tr))
            }
            let path = roundedTriangle(rot(pts.0), rot(pts.1), rot(pts.2), radius: R * 0.17)
            ctx.addPath(path)
            ctx.setStrokeColor(line)
            ctx.setLineWidth(outline * 2)
            ctx.setLineJoin(.round)
            ctx.strokePath()
            ctx.addPath(path)
            ctx.setFillColor(fill.cg())
            ctx.fillPath()
        }
        // 远侧耳朵（左后）
        let farPts = earTriangle(106, 164, 133, 1.50)
        let farFill: RGB = coat.pattern == .cow ? (coat.patch ?? coat.shade) : coat.shade
        drawEar(farPts, fill: farFill, twitch: -pose.earTwitch * 0.6, pivot: polar(rad(134), R * 0.64))
        // 近侧耳朵（右前）
        let nearPts = earTriangle(44, 104, 71, 1.58)
        drawEar(nearPts, fill: coat.fur, twitch: pose.earTwitch, pivot: polar(rad(74), R * 0.64))
        // 近侧耳内粉色
        let inner = roundedTriangle(polar(rad(58), R * 0.86), polar(rad(73), R * 1.26), polar(rad(96), R * 0.86), radius: R * 0.10)
        let tw = pose.earTwitch * 0.15
        let piv = polar(rad(74), R * 0.64)
        ctx.saveGState()
        ctx.translateBy(x: piv.x, y: piv.y)
        ctx.rotate(by: tw)
        ctx.translateBy(x: -piv.x, y: -piv.y)
        ctx.addPath(inner)
        ctx.setFillColor(coat.earInner.cg(0.95))
        ctx.fillPath()
        ctx.restoreGState()

        // ---- 头圆 ----
        let headRect = CGRect(x: -R, y: -R, width: R * 2, height: R * 2)
        let headPath = CGPath(ellipseIn: headRect, transform: nil)
        ctx.addPath(headPath)
        ctx.setStrokeColor(line)
        ctx.setLineWidth(outline * 2)
        ctx.strokePath()
        ctx.addPath(headPath)
        ctx.setFillColor(coat.fur.cg())
        ctx.fillPath()

        ctx.saveGState()
        ctx.addPath(headPath)
        ctx.clip()

        // 头部底暗
        let shadeGrad = CGGradient(colorsSpace: cs,
                                   colors: [coat.shade.cg(0.0), coat.shade.cg(0.55)] as CFArray,
                                   locations: [0.0, 1.0])!
        ctx.drawLinearGradient(shadeGrad, start: CGPoint(x: 0, y: R * 0.2), end: CGPoint(x: 0, y: -R * 1.0), options: [])
        // 头顶高光
        let rimGrad = CGGradient(colorsSpace: cs,
                                 colors: [coat.rim.cg(0.34), coat.rim.cg(0.0)] as CFArray,
                                 locations: [0.0, 1.0])!
        ctx.drawLinearGradient(rimGrad, start: CGPoint(x: 0, y: R + 0.5), end: CGPoint(x: 0, y: R - 6.5), options: [])

        // 头部花纹
        switch coat.pattern {
        case .cow:
            if let patch = coat.patch {
                ctx.setFillColor(patch.cg())
                ctx.addPath(ellipsePath(center: CGPoint(x: -4.2, y: 5.8), rx: 8.8, ry: 6.8, rotation: 0.35))
                ctx.fillPath()
            }
        case .tabby:
            if let stripe = coat.stripe {
                ctx.setStrokeColor(stripe.cg(0.9))
                ctx.setLineWidth(2.2)
                ctx.setLineCap(.round)
                // 额头 M 纹
                for (dx, dy, h) in [(-3.4, 11.2, 4.6), (0.4, 12.2, 5.0), (4.2, 11.6, 4.0)] as [(CGFloat, CGFloat, CGFloat)] {
                    ctx.move(to: CGPoint(x: dx + 0.4, y: dy + 2.4))
                    ctx.addQuadCurve(to: CGPoint(x: dx - 0.7, y: dy - h),
                                     control: CGPoint(x: dx - 0.9, y: dy - h * 0.3))
                    ctx.strokePath()
                }
                // 脸颊纹
                for (x0, y0) in [(-10.6, 3.6), (-11.4, 0.6)] as [(CGFloat, CGFloat)] {
                    ctx.move(to: CGPoint(x: x0 + 0.5, y: y0 + 1.2))
                    ctx.addQuadCurve(to: CGPoint(x: x0 - 1.6, y: y0 - 1.4), control: CGPoint(x: x0 - 0.4, y: y0))
                    ctx.strokePath()
                }
            }
        case .solid:
            break
        }
        ctx.restoreGState()

        // ---- 嘴套（浅色） ----
        ctx.addPath(ellipsePath(center: CGPoint(x: 5.6, y: -3.0), rx: 6.8, ry: 4.7, rotation: 0.05))
        ctx.setFillColor(coat.belly.cg(coat.pattern == .cow ? 0.92 : 0.50))
        ctx.fillPath()

        // ---- 腮红 ----
        let blushA = 0.28 + 0.25 * pose.happy
        ctx.addPath(ellipsePath(center: CGPoint(x: 10.6, y: -3.4), rx: 2.5, ry: 1.55))
        ctx.setFillColor(coat.blush.cg(blushA))
        ctx.fillPath()

        // ---- 眼睛 ----
        let eo = clamp(pose.eyeOpen)
        drawEye(ctx, cx: -5.6, cy: 1.8, w: 5.2, h: 7.0, eo: eo, pose: pose, coat: coat, far: true)
        drawEye(ctx, cx: 3.4, cy: 1.5, w: 6.0, h: 7.8, eo: eo, pose: pose, coat: coat, far: false)

        // ---- 鼻子 ----
        let nosePath = roundedTriangle(CGPoint(x: 6.0, y: -0.45), CGPoint(x: 9.4, y: -0.45), CGPoint(x: 7.7, y: -1.95), radius: 0.5)
        ctx.addPath(nosePath)
        ctx.setFillColor(coat.nose.cg())
        ctx.fillPath()
        ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.55))
        ctx.fillEllipse(in: CGRect(x: 6.9, y: -1.05, width: 0.9, height: 0.9))

        // ---- 嘴 ----
        let mouthPath = CGMutablePath()
        mouthPath.move(to: CGPoint(x: 7.7, y: -2.0))
        mouthPath.addQuadCurve(to: CGPoint(x: 5.1, y: -3.15), control: CGPoint(x: 6.65, y: -3.55))
        mouthPath.move(to: CGPoint(x: 7.7, y: -2.0))
        mouthPath.addQuadCurve(to: CGPoint(x: 10.35, y: -3.05), control: CGPoint(x: 8.75, y: -3.55))
        ctx.addPath(mouthPath)
        ctx.setStrokeColor(coat.mouth.cg())
        ctx.setLineWidth(1.15)
        ctx.setLineCap(.round)
        ctx.strokePath()

        let mo = clamp(pose.mouthOpen)
        if mo > 0.05 {
            let rect = CGRect(x: 9.0 - 1.55 * mo, y: -5.2 * mo - 1.3, width: 3.1 * mo, height: 3.4 * mo)
            ctx.setFillColor(coat.mouth.mix(RGB(0x3A1420), 0.35).cg(0.95))
            ctx.fillEllipse(in: rect)
            ctx.setStrokeColor(line)
            ctx.setLineWidth(1.0)
            ctx.strokeEllipse(in: rect)
            // 小舌头
            ctx.setFillColor(coat.blush.cg(0.9))
            ctx.fillEllipse(in: CGRect(x: 9.0 - 0.95 * mo, y: rect.minY + 0.5, width: 1.9 * mo, height: 1.9 * mo))
        }

        // ---- 胡须 ----
        let wx = pose.earTwitch * 0.4
        let f1 = sin(pose.time * 2.4) * 0.35
        ctx.setStrokeColor(coat.whisker.cg(0.62))
        ctx.setLineWidth(0.9)
        ctx.setLineCap(.round)
        let whiskers: [(CGPoint, CGPoint, CGPoint)] = [
            (CGPoint(x: 10.8, y: -2.0), CGPoint(x: 16.6, y: -1.5 + f1), CGPoint(x: 22.4, y: -0.2 + f1)),
            (CGPoint(x: 10.8, y: -2.6), CGPoint(x: 16.9, y: -2.9), CGPoint(x: 22.6, y: -3.2)),
            (CGPoint(x: 10.4, y: -3.3), CGPoint(x: 16.0, y: -4.4), CGPoint(x: 20.8, y: -5.9 - f1)),
            (CGPoint(x: 4.8, y: -3.2), CGPoint(x: 9.4, y: -4.6 + f1), CGPoint(x: 13.8, y: -5.6 + f1)),
            (CGPoint(x: 4.6, y: -4.0), CGPoint(x: 8.6, y: -5.6), CGPoint(x: 12.6, y: -7.0)),
        ]
        for (a, c, b) in whiskers {
            ctx.move(to: a)
            ctx.addQuadCurve(to: b, control: c)
            ctx.strokePath()
        }
        _ = wx

        ctx.restoreGState()
    }

    static func drawEye(_ ctx: CGContext, cx: CGFloat, cy: CGFloat, w: CGFloat, h: CGFloat, eo: CGFloat,
                        pose: CatPose, coat: Coat, far: Bool) {
        let line = coat.line.cg()
        if pose.happy > 0.5 {
            // 开心眯眼 ^ ^
            let p = CGMutablePath()
            p.move(to: CGPoint(x: cx - w * 0.52, y: cy - 0.5))
            p.addQuadCurve(to: CGPoint(x: cx + w * 0.52, y: cy - 0.5), control: CGPoint(x: cx, y: cy + h * 0.66))
            ctx.addPath(p)
            ctx.setStrokeColor(line)
            ctx.setLineWidth(2.1)
            ctx.setLineCap(.round)
            ctx.strokePath()
            return
        }
        if eo > 0.24 {
            let eh = h * eo
            let rect = CGRect(x: cx - w / 2, y: cy - eh / 2, width: w, height: eh)
            let ep = CGPath(ellipseIn: rect, transform: nil)
            ctx.saveGState()
            ctx.addPath(ep)
            ctx.clip()
            let cs = CGColorSpace(name: CGColorSpace.sRGB)!
            let grad = CGGradient(colorsSpace: cs,
                                  colors: [coat.eyeLight.cg(1), coat.eyeDeep.cg(1)] as CFArray,
                                  locations: [0.0, 1.0])!
            ctx.drawRadialGradient(grad,
                                   startCenter: CGPoint(x: cx + 0.6, y: cy + 0.8), startRadius: 0.2,
                                   endCenter: CGPoint(x: cx, y: cy), endRadius: w * 0.8,
                                   options: [.drawsAfterEndLocation])
            // 瞳孔
            let px = cx + pose.look.x * 1.6
            let py = cy + pose.look.y * 1.4
            let pw = w * (far ? 0.44 : 0.42)
            let ph = eh * 0.64
            ctx.setFillColor(coat.pupil.cg(1))
            ctx.fillEllipse(in: CGRect(x: px - pw / 2, y: py - ph / 2, width: pw, height: ph))
            // 高光
            let hr = w * 0.20
            ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.95))
            ctx.fillEllipse(in: CGRect(x: px - w * 0.24 - hr, y: cy + eh * 0.20, width: hr * 2, height: hr * 2.0))
            ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.72))
            let hr2 = hr * 0.48
            ctx.fillEllipse(in: CGRect(x: px + w * 0.16 - hr2, y: cy - eh * 0.28 - hr2, width: hr2 * 2, height: hr2 * 2))
            ctx.restoreGState()
            ctx.addPath(ep)
            ctx.setStrokeColor(coat.pupil.cg(0.9))
            ctx.setLineWidth(0.9)
            ctx.strokePath()
        } else {
            // 闭眼 ⌣
            let y0 = cy + 0.7
            let p = CGMutablePath()
            p.move(to: CGPoint(x: cx - w * 0.50, y: y0))
            p.addQuadCurve(to: CGPoint(x: cx + w * 0.50, y: y0), control: CGPoint(x: cx, y: y0 - h * 0.44))
            ctx.addPath(p)
            ctx.setStrokeColor(line)
            ctx.setLineWidth(1.9)
            ctx.setLineCap(.round)
            ctx.strokePath()
        }
    }

    // MARK: - 挥爪

    static func drawSwatArm(_ ctx: CGContext, geo: Posture, pose: CatPose, coat: Coat) {
        let p = geo.swatP
        // 挥爪残影弧线
        let trailA = sin(clamp((p - 0.22) / 0.50) * .pi) * 0.55
        if trailA > 0.03 {
            let sh = geo.swatShoulder
            let rr = geo.swatRadius + 6.0
            let arc = CGMutablePath()
            arc.addArc(center: sh, radius: rr, startAngle: rad(46), endAngle: geo.swatAngle, clockwise: true)
            ctx.addPath(arc)
            ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: trailA))
            ctx.setLineWidth(2.6)
            ctx.setLineCap(.round)
            ctx.strokePath()
            let arc2 = CGMutablePath()
            arc2.addArc(center: sh, radius: rr + 3.6, startAngle: rad(50), endAngle: lerp(rad(46), geo.swatAngle, 0.55), clockwise: true)
            ctx.addPath(arc2)
            ctx.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: trailA * 0.5))
            ctx.setLineWidth(1.3)
            ctx.strokePath()
        }
        let sock = coat.fur.mix(coat.belly, 0.45)
        let pawW: CGFloat = 11.0, pawH: CGFloat = 8.6
        let foot = CGPoint(x: geo.swatPaw.x - 0.9, y: geo.swatPaw.y - pawH * 0.46)
        drawLeg(ctx, hip: geo.swatShoulder, foot: foot, bend: 2.0 * sin(clamp(p) * .pi),
                tone: coat.fur, sock: sock, coat: coat, lineW: 6.3, pawW: pawW, pawH: pawH)
    }

    // MARK: - Zzz

    static func drawZzz(_ ctx: CGContext, geo: Posture, pose: CatPose, g: CGPoint) {
        let amt = smoothstep(0.55, 0.95, pose.nap)
        if amt < 0.02 { return }
        let hx = g.x + geo.head.x * pose.facing * pose.scale
        let hy = g.y + geo.head.y * pose.scale
        for i in 0..<3 {
            let cyc = (pose.time * 0.55 + CGFloat(i) / 3).truncatingRemainder(dividingBy: 1)
            let appear = smoothstep(0.0, 0.18, cyc) * (1 - smoothstep(0.70, 1.0, cyc))
            let alpha = appear * amt
            if alpha < 0.03 { continue }
            let size = (12 + 8 * cyc) * pose.scale * 0.85
            let x = hx + (9 + 22 * cyc) * pose.scale + sin(cyc * 7 + CGFloat(i) * 2) * 2.4 * pose.scale
            let y = hy + (12 + 38 * cyc) * pose.scale
            let font = NSFont.systemFont(ofSize: size, weight: .black)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: alpha),
                .strokeColor: NSColor(srgbRed: 0.17, green: 0.14, blue: 0.28, alpha: alpha * 0.95),
                .strokeWidth: -6.0,
            ]
            NSAttributedString(string: "Z", attributes: attrs).draw(at: CGPoint(x: x, y: y))
        }
    }

    // MARK: - 粒子

    static func drawParticles(_ ctx: CGContext, particles: [Particle], origin: CGPoint) {
        guard !particles.isEmpty else { return }
        for pt in particles {
            let k = clamp(pt.age / max(pt.life, 0.001))
            let p = CGPoint(x: pt.pos.x - origin.x, y: pt.pos.y - origin.y)
            switch pt.kind {
            case .spark:
                let a = pow(1 - k, 0.6)
                let r = pt.size * (0.6 + 0.5 * sin(k * .pi))
                star(ctx, center: p, r: r, inner: r * 0.34, points: 4, rotation: pt.seed, color: pt.tint.cg(a))
                star(ctx, center: p, r: r * 0.5, inner: r * 0.17, points: 4, rotation: pt.seed, color: CGColor(srgbRed: 1, green: 1, blue: 1, alpha: a * 0.9))
            case .heart:
                let a = min(1, k * 6) * pow(1 - k, 0.5)
                let s = pt.size * (0.7 + 0.4 * min(1, k * 4))
                heartShape(ctx, center: p, s: s * 1.22, color: CGColor(srgbRed: 0.2, green: 0.12, blue: 0.2, alpha: a * 0.55))
                heartShape(ctx, center: p, s: s, color: pt.tint.cg(a))
                ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: a * 0.6))
                ctx.fillEllipse(in: CGRect(x: p.x - s * 0.58, y: p.y + s * 0.10, width: s * 0.28, height: s * 0.28))
            case .dust:
                let a = (1 - k) * 0.42
                let r = pt.size * (1 + k * 1.4)
                ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: a))
                ctx.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r * 0.8, width: r * 2, height: r * 1.6))
            case .ring:
                let a = (1 - k) * 0.8
                let r = pt.size * (0.4 + 2.2 * k)
                ctx.setStrokeColor(pt.tint.cg(a))
                ctx.setLineWidth(max(1.0, 2.4 * (1 - k)))
                ctx.strokeEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
            }
        }
    }

    static func star(_ ctx: CGContext, center: CGPoint, r: CGFloat, inner: CGFloat, points: Int, rotation: CGFloat, color: CGColor) {
        let path = CGMutablePath()
        for i in 0..<(points * 2) {
            let ang = rotation + CGFloat(i) * .pi / CGFloat(points)
            let rr = i % 2 == 0 ? r : inner
            let pt = CGPoint(x: center.x + cos(ang) * rr, y: center.y + sin(ang) * rr)
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        ctx.addPath(path)
        ctx.setFillColor(color)
        ctx.fillPath()
    }

    static func heartShape(_ ctx: CGContext, center: CGPoint, s: CGFloat, color: CGColor) {
        // s ≈ 爱心宽度的一半
        let cx = center.x, cy = center.y
        let p = CGMutablePath()
        p.move(to: CGPoint(x: cx, y: cy - s * 0.92))
        p.addCurve(to: CGPoint(x: cx - s, y: cy + s * 0.12),
                   control1: CGPoint(x: cx - s * 0.42, y: cy - s * 0.52),
                   control2: CGPoint(x: cx - s * 1.02, y: cy - s * 0.22))
        p.addCurve(to: CGPoint(x: cx, y: cy + s * 0.50),
                   control1: CGPoint(x: cx - s * 0.98, y: cy + s * 0.72),
                   control2: CGPoint(x: cx - s * 0.18, y: cy + s * 0.76))
        p.addCurve(to: CGPoint(x: cx + s, y: cy + s * 0.12),
                   control1: CGPoint(x: cx + s * 0.18, y: cy + s * 0.76),
                   control2: CGPoint(x: cx + s * 0.98, y: cy + s * 0.72))
        p.addCurve(to: CGPoint(x: cx, y: cy - s * 0.92),
                   control1: CGPoint(x: cx + s * 1.02, y: cy - s * 0.22),
                   control2: CGPoint(x: cx + s * 0.42, y: cy - s * 0.52))
        p.closeSubpath()
        ctx.addPath(p)
        ctx.setFillColor(color)
        ctx.fillPath()
    }

    // MARK: - 曲线工具

    static func smoothCurve(_ pts: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        guard pts.count > 2 else { return polylinePath(pts) }
        path.move(to: pts[0])
        for i in 0..<(pts.count - 1) {
            let p0 = i > 0 ? pts[i - 1] : pts[i]
            let p1 = pts[i]
            let p2 = pts[i + 1]
            let p3 = i + 2 < pts.count ? pts[i + 2] : p2
            let c1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let c2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: c1, control2: c2)
        }
        return path
    }
}
