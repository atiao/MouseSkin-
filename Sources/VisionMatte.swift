import AppKit
import CoreImage
import Foundation
import Vision

/// 基于 macOS Vision 的本地人像分割（无需联网、无需第三方模型）
/// 仅对检测到人物的图片做透明背景处理；未检测到人物时保留原图，避免误伤非人像素材
enum VisionMatte {
    enum MatteError: Error, CustomStringConvertible {
        case load(String)
        case noMask
        case write(String)
        var description: String {
            switch self {
            case .load(let s): return "无法读取图片：\(s)"
            case .noMask: return "未检测到人物"
            case .write(let s): return "写出 PNG 失败：\(s)"
            }
        }
    }

    /// 只保留最大的人物连通域，并过滤空/全满掩码
    /// Vision 对非人像图偶尔返回全空掩码；多人同框时会把旁边的人一起保留，
    /// 这里用 4 邻接连通域筛出主体人物，避免整图被扣没或残留路人。
    private static func keepLargestPerson(in pb: CVPixelBuffer) -> CVPixelBuffer? {
        guard CVPixelBufferGetPixelFormatType(pb) == kCVPixelFormatType_OneComponent8,
              CVPixelBufferLockBaseAddress(pb, .readOnly) == kCVReturnSuccess else { return nil }
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        let w = CVPixelBufferGetWidth(pb), h = CVPixelBufferGetHeight(pb)
        let rowBytes = CVPixelBufferGetBytesPerRow(pb)
        guard w > 0, h > 0, let base = CVPixelBufferGetBaseAddress(pb) else { return nil }
        let ptr = base.assumingMemoryBound(to: UInt8.self)
        let total = w * h
        var label = [Int32](repeating: 0, count: total)
        var queue = [Int32](repeating: 0, count: total)
        var bestId: Int32 = 0, bestSize = 0, compId: Int32 = 0
        for start in 0..<total {
            if ptr[(start / w) * rowBytes + (start % w)] <= 127 || label[start] != 0 { continue }
            compId += 1
            var head = 0, tail = 0
            queue[tail] = Int32(start); tail += 1
            label[start] = compId
            while head < tail {
                let p = Int(queue[head]); head += 1
                let x = p % w, y = p / w
                var nb: [Int] = []
                if x > 0 { nb.append(p - 1) }
                if x + 1 < w { nb.append(p + 1) }
                if y > 0 { nb.append(p - w) }
                if y + 1 < h { nb.append(p + w) }
                for n in nb {
                    if label[n] == 0 && ptr[(n / w) * rowBytes + (n % w)] > 127 {
                        label[n] = compId
                        queue[tail] = Int32(n); tail += 1
                    }
                }
            }
            if tail > bestSize { bestSize = tail; bestId = compId }
        }
        let ratio = Double(bestSize) / Double(max(1, total))
        guard bestId != 0, ratio >= 0.005, ratio <= 0.98 else { return nil }

        // 写入独立的像素缓冲，避免 CoreImage 复用 Vision 原缓冲的旧纹理
        var outPB: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
        ]
        guard CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_OneComponent8,
                                  attrs as CFDictionary, &outPB) == kCVReturnSuccess,
              let dest = outPB,
              CVPixelBufferLockBaseAddress(dest, []) == kCVReturnSuccess,
              let destBase = CVPixelBufferGetBaseAddress(dest) else { return nil }
        defer { CVPixelBufferUnlockBaseAddress(dest, []) }
        let dst = destBase.assumingMemoryBound(to: UInt8.self)
        let dstRow = CVPixelBufferGetBytesPerRow(dest)
        memset(destBase, 0, dstRow * h)
        for p in 0..<total where label[p] == bestId {
            dst[(p / w) * dstRow + (p % w)] = ptr[(p / w) * rowBytes + (p % w)]
        }
        return dest
    }

    /// 返回带透明通道的 PNG 数据；未检测到人物时返回 nil
    static func matte(data: Data, feather: Double) throws -> Data? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let cg = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
            throw MatteError.load("内存图片")
        }
        let req = VNGeneratePersonSegmentationRequest()
        req.qualityLevel = .accurate
        req.outputPixelFormat = kCVPixelFormatType_OneComponent8
        try VNImageRequestHandler(cgImage: cg, options: [:]).perform([req])
        guard let result = req.results?.first,
              let pb = keepLargestPerson(in: result.pixelBuffer) else { return nil }

        let mw = CGFloat(CVPixelBufferGetWidth(pb))
        let mh = CGFloat(CVPixelBufferGetHeight(pb))
        guard mw > 0, mh > 0 else { return nil }
        let mask = CIImage(cvPixelBuffer: pb).transformed(
            by: CGAffineTransform(scaleX: CGFloat(cg.width) / mw, y: CGFloat(cg.height) / mh)
        )
        let soft = feather > 0
            ? mask.applyingFilter("CIGaussianBlur", parameters: ["inputRadius": feather])
            : mask
        let original = CIImage(cgImage: cg)
        let clear = CIImage(color: .clear).cropped(to: original.extent)
        let comp = original.applyingFilter("CIBlendWithMask", parameters: [
            "inputBackgroundImage": clear,
            "inputMaskImage": soft,
        ])
        let ctx = CIContext(options: nil)
        guard let outCG = ctx.createCGImage(comp, from: original.extent),
              let outData = NSBitmapImageRep(cgImage: outCG).representation(using: .png, properties: [:]) else {
            throw MatteError.write("内存图片")
        }
        return outData
    }

    static func matteFile(_ path: String, feather: Double) throws -> Bool {
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        guard let out = try matte(data: data, feather: feather) else { return false }
        try out.write(to: URL(fileURLWithPath: path), options: .atomic)
        return true
    }

    /// CLI：`--matte <in> <out> [--feather N]` 或 `--matte-dir <dir> [--feather N]`
    static func runCLI(_ args: [String]) -> Int32 {
        func featherValue() -> Double {
            guard let i = args.firstIndex(of: "--feather"), i + 1 < args.count,
                  let v = Double(args[i + 1]) else { return 1.5 }
            return min(5, max(0, v))
        }
        let feather = featherValue()
        if let i = args.firstIndex(of: "--matte"), i + 2 < args.count {
            let inp = args[i + 1], out = args[i + 2]
            do {
                let data = try Data(contentsOf: URL(fileURLWithPath: inp))
                guard let outData = try matte(data: data, feather: feather) else {
                    fputs("未检测到人物，保留原图\n", stderr)
                    try? data.write(to: URL(fileURLWithPath: out), options: .atomic)
                    print("{\"ok\":true,\"count\":0,\"skipped\":1,\"skippedFiles\":[]}")
                    return 0
                }
                try outData.write(to: URL(fileURLWithPath: out), options: .atomic)
                print("{\"ok\":true,\"count\":1,\"skipped\":0,\"skippedFiles\":[]}")
                return 0
            } catch {
                fputs("matte error: \(error)\n", stderr)
                return 1
            }
        }
        if let i = args.firstIndex(of: "--matte-dir"), i + 1 < args.count {
            let dir = args[i + 1]
            let fm = FileManager.default
            guard let en = fm.enumerator(atPath: dir) else {
                fputs("目录不存在：\(dir)\n", stderr)
                return 1
            }
            let exts: Set<String> = ["png", "jpg", "jpeg", "webp", "tif", "tiff", "bmp", "gif"]
            var files: [String] = []
            while let rel = en.nextObject() as? String {
                if exts.contains((rel as NSString).pathExtension.lowercased()) {
                    files.append((dir as NSString).appendingPathComponent(rel))
                }
            }
            files.sort()
            var ok = 0, skipped = 0
            var errs: [String] = []
            var skippedFiles: [String] = []
            for f in files {
                do {
                    if try matteFile(f, feather: feather) { ok += 1 }
                    else { skipped += 1; skippedFiles.append((f as NSString).lastPathComponent) }
                } catch {
                    errs.append("\((f as NSString).lastPathComponent): \(error)")
                }
            }
            let obj: [String: Any] = [
                "ok": errs.isEmpty, "count": ok, "skipped": skipped,
                "skippedFiles": skippedFiles, "errors": errs,
            ]
            if let jd = try? JSONSerialization.data(withJSONObject: obj),
               let js = String(data: jd, encoding: .utf8) { print(js) }
            return errs.isEmpty ? 0 : 1
        }
        return -1
    }
}
