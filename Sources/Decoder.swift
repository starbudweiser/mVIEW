// mVIEW — décodage des images (ImageIO), PDF (PDFKit), aperçus Sketch, dossier.
import AppKit
import ImageIO
import PDFKit
import UniformTypeIdentifiers

struct FileInfo {
    var name = "", bytes: Int64 = 0, width = 0, height = 0, format = "", profile = "", modified: Date? = nil, pages = 1, frames = 1
}

struct Decoded {
    var frames: [CGImage] = []
    var delays: [Double] = []
    var info = FileInfo()
}

enum Decoder {
    static let animatedExt: Set<String> = ["gif", "webp", "png", "apng"]

    static func isViewable(_ url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        if ext == "sketch" { return true }
        guard let t = UTType(filenameExtension: ext) else { return false }
        return t.conforms(to: .image) || t.conforms(to: .pdf)
    }

    static func list(dir: URL) -> [URL] {
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey, .isDirectoryKey]
        let all = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles])) ?? []
        let files = all.filter { isViewable($0) && ((try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) != true) }
        switch Prefs.sort {
        case 1: return files.sorted { (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate ?? .distantPast) ?? .distantPast > (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate ?? .distantPast) ?? .distantPast }
        case 2: return files.sorted { ((try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) > ((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
        default: return files.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        }
    }

    static func pageCount(_ url: URL) -> Int { url.pathExtension.lowercased() == "pdf" ? (PDFDocument(url: url)?.pageCount ?? 1) : 1 }

    /// Décode un fichier. `page` : page du PDF. Les PDF doivent être décodés sur le thread principal.
    static func decode(_ url: URL, page: Int) -> Decoded? {
        var d = Decoded()
        let ext = url.pathExtension.lowercased()
        let rv = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
        d.info.name = url.lastPathComponent; d.info.bytes = Int64(rv?.fileSize ?? 0); d.info.modified = rv?.contentModificationDate
        d.info.format = UTType(filenameExtension: ext)?.localizedDescription ?? ext.uppercased()

        if ext == "pdf" {
            guard let doc = PDFDocument(url: url), doc.pageCount > 0, let pg = doc.page(at: min(page, doc.pageCount - 1)) else { return nil }
            let r = pg.bounds(for: .cropBox)
            let k = min(3.0, 3200 / max(r.width, r.height))
            let ns = pg.thumbnail(of: NSSize(width: r.width * k, height: r.height * k), for: .cropBox)
            guard let cg = ns.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
            d.frames = [cg]; d.delays = [0]; d.info.width = Int(r.width); d.info.height = Int(r.height); d.info.pages = doc.pageCount
            d.info.profile = "PDF"
            return d
        }
        var source: CGImageSource?
        if ext == "sketch" {
            let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/unzip"); p.arguments = ["-p", url.path, "previews/preview.png"]
            let pipe = Pipe(); p.standardOutput = pipe; p.standardError = FileHandle.nullDevice
            try? p.run(); let data = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
            source = CGImageSourceCreateWithData(data as CFData, nil)
        } else { source = CGImageSourceCreateWithURL(url as CFURL, nil) }
        guard let src = source else { return nil }
        let count = CGImageSourceGetCount(src)
        guard count > 0, let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else { return nil }
        let pw = props[kCGImagePropertyPixelWidth] as? Int ?? 0, ph = props[kCGImagePropertyPixelHeight] as? Int ?? 0
        d.info.width = pw; d.info.height = ph
        d.info.profile = props[kCGImagePropertyProfileName] as? String ?? ""
        func frame(_ i: Int, _ maxPx: Int) -> CGImage? {
            let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                      kCGImageSourceThumbnailMaxPixelSize: maxPx, kCGImageSourceShouldCacheImmediately: true]
            return CGImageSourceCreateThumbnailAtIndex(src, i, o as CFDictionary) ?? CGImageSourceCreateImageAtIndex(src, i, nil)
        }
        let animated = count > 1 && animatedExt.contains(ext)
        if animated {
            for i in 0..<min(count, 600) {
                guard let f = frame(i, 4096) else { continue }
                d.frames.append(f)
                let pr = CGImageSourceCopyPropertiesAtIndex(src, i, nil) as? [CFString: Any]
                var delay = 0.1
                if let g = pr?[kCGImagePropertyGIFDictionary] as? [CFString: Any] { delay = (g[kCGImagePropertyGIFUnclampedDelayTime] as? Double) ?? (g[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1 }
                else if let w = pr?[kCGImagePropertyWebPDictionary] as? [CFString: Any] { delay = (w[kCGImagePropertyWebPUnclampedDelayTime] as? Double) ?? (w[kCGImagePropertyWebPDelayTime] as? Double) ?? 0.1 }
                else if let a = pr?[kCGImagePropertyPNGDictionary] as? [CFString: Any] { delay = (a[kCGImagePropertyAPNGUnclampedDelayTime] as? Double) ?? (a[kCGImagePropertyAPNGDelayTime] as? Double) ?? 0.1 }
                d.delays.append(delay < 0.02 ? 0.1 : delay)
            }
            d.info.frames = d.frames.count
        } else if let f = frame(0, min(max(max(pw, ph), 64), 16384)) { d.frames = [f]; d.delays = [0] }
        return d.frames.isEmpty ? nil : d
    }
}
