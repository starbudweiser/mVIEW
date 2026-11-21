// mVIEW — barre de vignettes repliable (chargement paresseux des seules vignettes visibles).
import AppKit
import ImageIO

@MainActor
final class ThumbStrip: NSScrollView {
    private final class Doc: NSView {
        var urls: [URL] = [], selected = 0
        var cache: [Int: CGImage] = [:], pending: Set<Int> = []
        var onSelect: ((Int) -> Void)?
        let cell: CGFloat = 76, h: CGFloat = 58
        override var isFlipped: Bool { true }
        func idx(_ r: NSRect) -> Range<Int> { guard !urls.isEmpty else { return 0..<0 }; let a = max(Int(r.minX / cell), 0), b = min(Int(r.maxX / cell) + 1, urls.count); return a..<max(a, b) }
        override func draw(_ r: NSRect) {
            for i in idx(r) {
                let f = NSRect(x: CGFloat(i) * cell + 4, y: 6, width: cell - 8, height: h)
                let p = NSBezierPath(roundedRect: f, xRadius: 6, yRadius: 6)
                Mat.canvas.setFill(); p.fill()
                if let cg = cache[i] {
                    NSGraphicsContext.current?.saveGraphicsState(); p.addClip()
                    let k = max(f.width / CGFloat(cg.width), f.height / CGFloat(cg.height))
                    let w = CGFloat(cg.width) * k, hh = CGFloat(cg.height) * k
                    NSImage(cgImage: cg, size: .zero).draw(in: NSRect(x: f.midX - w / 2, y: f.midY - hh / 2, width: w, height: hh), from: .zero, operation: .sourceOver, fraction: i == selected ? 1 : 0.78, respectFlipped: true, hints: nil)
                    NSGraphicsContext.current?.restoreGraphicsState()
                } else { load(i) }
                if i == selected { Mat.ink.setStroke(); let q = NSBezierPath(roundedRect: f.insetBy(dx: -1, dy: -1), xRadius: 7, yRadius: 7); q.lineWidth = 2.5; q.stroke() }
            }
        }
        func load(_ i: Int) {
            guard !pending.contains(i), urls.indices.contains(i) else { return }
            pending.insert(i); let u = urls[i]
            DispatchQueue.global(qos: .utility).async {
                var img: CGImage?
                if u.pathExtension.lowercased() != "pdf", u.pathExtension.lowercased() != "sketch", let s = CGImageSourceCreateWithURL(u as CFURL, nil) {
                    img = CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 160] as CFDictionary)
                }
                DispatchQueue.main.async { MainActor.assumeIsolated { [weak self] in
                    guard let s = self, s.urls.indices.contains(i), s.urls[i] == u else { return }
                    s.pending.remove(i); if let img = img { s.cache[i] = img; s.setNeedsDisplay(NSRect(x: CGFloat(i) * s.cell, y: 0, width: s.cell, height: s.frame.height)) }
                } }
            }
        }
        override func mouseDown(with e: NSEvent) { let i = Int(convert(e.locationInWindow, from: nil).x / cell); if urls.indices.contains(i) { onSelect?(i) } }
    }
    private let doc = Doc()
    var onSelect: ((Int) -> Void)? { get { doc.onSelect } set { doc.onSelect = newValue } }

    override init(frame f: NSRect) {
        super.init(frame: f)
        hasHorizontalScroller = false; hasVerticalScroller = false; drawsBackground = true; backgroundColor = Mat.window
        documentView = doc; contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(forName: NSView.boundsDidChangeNotification, object: contentView, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.doc.needsDisplay = true } }
    }
    required init?(coder: NSCoder) { fatalError() }
    override func scrollWheel(with e: NSEvent) {   // la molette verticale fait défiler horizontalement
        let d = abs(e.scrollingDeltaX) > abs(e.scrollingDeltaY) ? e.scrollingDeltaX : e.scrollingDeltaY
        var o = contentView.bounds.origin; o.x = min(max(o.x - d * (e.hasPreciseScrollingDeltas ? 1 : 8), 0), max(doc.frame.width - bounds.width, 0))
        contentView.scroll(to: o); reflectScrolledClipView(contentView)
    }
    func set(urls: [URL], selected: Int) {
        if doc.urls != urls { doc.urls = urls; doc.cache = [:]; doc.pending = [] }
        doc.selected = selected
        doc.frame = NSRect(x: 0, y: 0, width: max(CGFloat(urls.count) * doc.cell, bounds.width), height: 70)
        let x = CGFloat(selected) * doc.cell + doc.cell / 2 - bounds.width / 2
        contentView.scroll(to: NSPoint(x: min(max(x, 0), max(doc.frame.width - bounds.width, 0)), y: 0)); reflectScrolledClipView(contentView)
        doc.needsDisplay = true
    }
}
