import AppKit
import CoreGraphics
import Foundation
import ImageIO

// MARK: - 渲染器协议（内置矢量猫与素材包共用同一套“大脑”）

protocol PetRenderer {
    func draw(ctx: CGContext, pose: CatPose, particles: [Particle], origin: CGPoint)
}

/// 内置原创矢量小猫（程序化绘制，不依赖任何素材文件）
struct VectorCatRenderer: PetRenderer {
    func draw(ctx: CGContext, pose: CatPose, particles: [Particle], origin: CGPoint) {
        CatArt.draw(ctx: ctx, pose: pose, particles: particles, origin: origin)
    }
}

// MARK: - 素材包（manifest.json + 帧图片 + 可选声音）

struct PointSpec: Codable { var x: CGFloat; var y: CGFloat }
struct CanvasSpec: Codable { var width: CGFloat; var height: CGFloat }

struct AnimationSpec: Codable {
    var frames: [String]
    var fps: Double?
    var loop: Bool?
}

struct SoundSpec: Codable {
    var file: String
    var volume: Float?
}

/// manifest.json 结构（详见 README「素材包格式」）
/// - canvas：逻辑画布尺寸（点），帧图片可高于此分辨率（2x）
/// - hotspot：画布坐标系内的“热点”，左上角为原点，y 向下；该点会落在锚点上
/// - follow：锚点相对指针的偏移（本地单位，随朝向镜像）；默认 (0,0) 表示热点即指针
/// - animations：idle / walk / run / click / roll / nap / drag 均为可选，缺失自动回退（run→walk→idle ...）
struct ThemeManifest: Codable {
    var name: String?
    var version: Int?
    var canvas: CanvasSpec
    var hotspot: PointSpec
    var scale: CGFloat?
    var mirror: Bool?
    var particles: Bool?
    var follow: PointSpec?
    var animations: [String: AnimationSpec]
    var sounds: [String: SoundSpec]?
}

struct AssetPack {
    let directory: URL
    let manifest: ThemeManifest
    let frames: [String: [CGImage]]
    let name: String
    let scale: CGFloat          // 素材包默认体型系数
    let mirror: Bool            // 朝左时是否水平镜像
    let particles: Bool         // 是否启用内置星火 / 爱心 / 尘土
    let follow: CGPoint
    let soundNames: [String]

    var frameCount: Int { frames.values.reduce(0) { $0 + $1.count } }
}

enum ThemeError: Error, CustomStringConvertible {
    case missing(String)
    case badManifest(String)
    case badImage(String)

    var description: String {
        switch self {
        case .missing(let m): return "缺少文件：\(m)"
        case .badManifest(let m): return "manifest.json 解析失败：\(m)"
        case .badImage(let m): return "图片无法读取：\(m)"
        }
    }
}

enum ThemeLoader {
    static func loadPack(from dir: URL) throws -> AssetPack {
        let manifestURL = dir.appendingPathComponent("manifest.json")
        guard let data = try? Data(contentsOf: manifestURL) else { throw ThemeError.missing("manifest.json") }
        let manifest: ThemeManifest
        do {
            manifest = try JSONDecoder().decode(ThemeManifest.self, from: data)
        } catch {
            throw ThemeError.badManifest("\(error)")
        }
        guard !manifest.animations.isEmpty else { throw ThemeError.badManifest("animations 不能为空") }

        var frames: [String: [CGImage]] = [:]
        for (name, anim) in manifest.animations {
            guard !anim.frames.isEmpty else { throw ThemeError.badManifest("动画 \(name) 没有帧") }
            var imgs: [CGImage] = []
            for rel in anim.frames {
                let url = dir.appendingPathComponent(rel)
                guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
                      let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
                    throw ThemeError.badImage("\(name): \(rel)")
                }
                imgs.append(img)
            }
            frames[name] = imgs
        }

        let sounds = manifest.sounds ?? [:]
        for (key, spec) in sounds {
            let url = dir.appendingPathComponent(spec.file)
            guard FileManager.default.fileExists(atPath: url.path) else {
                throw ThemeError.missing("声音 \(key)：\(spec.file)")
            }
        }

        return AssetPack(
            directory: dir,
            manifest: manifest,
            frames: frames,
            name: manifest.name ?? dir.lastPathComponent,
            scale: manifest.scale ?? 1.0,
            mirror: manifest.mirror ?? true,
            particles: manifest.particles ?? false,
            follow: CGPoint(x: manifest.follow?.x ?? 0, y: manifest.follow?.y ?? 0),
            soundNames: sounds.keys.sorted())
    }
}

// MARK: - 素材包渲染器（上传的图片素材 → 按状态选帧绘制）

final class SpriteRenderer: PetRenderer {
    let pack: AssetPack

    init(pack: AssetPack) { self.pack = pack }

    func draw(ctx: CGContext, pose: CatPose, particles: [Particle], origin: CGPoint) {
        // 可选：素材包开启 particles 时叠加引擎内置粒子（尘土在后，星火/爱心在前）
        if pack.particles && !particles.isEmpty {
            CatArt.drawParticles(ctx, particles: particles.filter { $0.kind == .dust }, origin: origin)
        }
        if let img = pickFrame(pose) {
            let g = CGPoint(x: pose.ground.x - origin.x, y: pose.ground.y - origin.y)
            let cw = pack.manifest.canvas.width
            let ch = pack.manifest.canvas.height
            let hx = pack.manifest.hotspot.x
            let hy = pack.manifest.hotspot.y
            // 画布坐标（左上原点、y 向下）→ 本地坐标（y 向上，热点在原点）
            let rect = CGRect(x: -hx, y: -(ch - hy), width: cw, height: ch)

            ctx.saveGState()
            ctx.translateBy(x: g.x, y: g.y)
            let flip: CGFloat = (pack.mirror && pose.facing < 0) ? -1 : 1
            ctx.scaleBy(x: pose.scale * flip, y: pose.scale)
            ctx.interpolationQuality = .high
            ctx.draw(img, in: rect)
            ctx.restoreGState()
        }
        if pack.particles && !particles.isEmpty {
            CatArt.drawParticles(ctx, particles: particles.filter { $0.kind != .dust }, origin: origin)
        }
    }

    private func anim(_ name: String) -> (AnimationSpec, [CGImage])? {
        guard let spec = pack.manifest.animations[name],
              let imgs = pack.frames[name], !imgs.isEmpty else { return nil }
        return (spec, imgs)
    }

    private func loopIndex(_ spec: AnimationSpec, _ count: Int, _ time: CGFloat) -> Int {
        let fps = CGFloat(spec.fps ?? 10)
        return abs(Int(floor(time * fps))) % count
    }

    /// 走路 / 奔跑帧与步态相位绑定，走得快就播得快
    private func cycleIndex(_ count: Int, phase: CGFloat) -> Int {
        var c = (phase / (2 * .pi)).truncatingRemainder(dividingBy: 1)
        if c < 0 { c += 1 }
        return min(count - 1, max(0, Int(c * CGFloat(count))))
    }

    private func pickFrame(_ pose: CatPose) -> CGImage? {
        // 1) 特殊动作优先：打滚 → 单击 → 拖动 → 跑 → 走 → 睡 → 待机
        if pose.roll >= 0, let (_, imgs) = anim("roll") {
            return imgs[min(imgs.count - 1, max(0, Int(clamp(pose.roll) * CGFloat(imgs.count))))]
        }
        if pose.swat >= 0, let (_, imgs) = anim("click") {
            return imgs[min(imgs.count - 1, max(0, Int(clamp(pose.swat) * CGFloat(imgs.count))))]
        }
        if pose.dragging, let (spec, imgs) = anim("drag") {
            return imgs[loopIndex(spec, imgs.count, pose.time)]
        }
        if pose.gait > 0.62, let (_, imgs) = anim("run") {
            return imgs[cycleIndex(imgs.count, phase: pose.walkPhase)]
        }
        if pose.gait > 0.10, let (_, imgs) = anim("walk") {
            return imgs[cycleIndex(imgs.count, phase: pose.walkPhase)]
        }
        if pose.nap > 0.55, let (spec, imgs) = anim("nap") {
            return imgs[loopIndex(spec, imgs.count, pose.time)]
        }
        if let (spec, imgs) = anim("idle") {
            return imgs[loopIndex(spec, imgs.count, pose.time)]
        }
        if let (spec, imgs) = anim("walk") ?? anim("run") {
            return imgs[loopIndex(spec, imgs.count, pose.time)]
        }
        if let key = pack.frames.keys.sorted().first, let imgs = pack.frames[key], !imgs.isEmpty {
            return imgs[Int(pose.time * 6) % imgs.count]
        }
        return nil
    }
}

// MARK: - 素材包声音（仅当素材包带声音且启动时显式传入 --sound 才播放，默认静音）

final class PackSoundPlayer {
    private let dir: URL
    private let specs: [String: SoundSpec]
    private var active: [NSSound] = []

    init?(pack: AssetPack, enabled: Bool) {
        guard enabled, let sounds = pack.manifest.sounds, !sounds.isEmpty else { return nil }
        self.dir = pack.directory
        self.specs = sounds
    }

    func play(_ event: String) {
        guard let spec = specs[event] else { return }
        let url = dir.appendingPathComponent(spec.file)
        guard let snd = NSSound(contentsOf: url, byReference: true) else { return }
        snd.volume = spec.volume ?? 1.0
        active.removeAll { !$0.isPlaying }
        active.append(snd)
        snd.play()
    }
}
