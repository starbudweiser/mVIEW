// mVIEW — zone d'affichage : zoom, déplacement, rotation, animation.
import AppKit

@MainActor
final class CanvasView: NSView {
    var frames: [CGImage] = [], delays: [Double] = [], frameIndex = 0
    var rot = 0
    var fit = true
    var scale: CGFloat = 1               // pixels écran par pixel image
    var center = CGPoint(x: 0.5, y: 0.5) // point image (0…1) au centre de la vue
    var message: String?                 // texte d'état vide / erreur
    var playing = true
    var onChange: (() -> Void)?
    var onUserView: (() -> Void)?        // changement de vue par l'utilisateur (liaison)
    var onNavigate: ((Int) -> Void)?
    var onPage: ((Int) -> Void)?
    var onDrop: (([URL]) -> Void)?
    private var timer: Timer?

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var isOpaque: Bool { true }
    var backing: CGFloat { window?.backingScaleFactor ?? 2 }
    var img: CGImage? { frames.isEmpty ? nil : frames[min(frameIndex, frames.count - 1)] }
    var size: CGSize {   // taille en pixels après rotation
        guard let i = img else { return .zero }
        return rot % 2 == 0 ? CGSize(width: i.width, height: i.height) : CGSize(width: i.height, height: i.width)
    }
    var fitScale: CGFloat {
        let s = size; guard s.width > 0, bounds.width > 0 else { return 1 }
        return min(bounds.width * backing / s.width, bounds.height * backing / s.height, 1)
    }
    var currentScale: CGFloat { fit ? fitScale : scale }
    var rel: CGFloat { currentScale / max(fitScale, 0.0001) }

    override init(frame f: NSRect) {
        super.init(frame: f)
        registerForDraggedTypes([.fileURL])
        NotificationCenter.default.addObserver(forName: Prefs.changed, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.needsDisplay = true } }
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: contenu
    func show(_ d: Decoded) {
        timer?.invalidate(); frames = d.frames; delays = d.delays; frameIndex = 0; rot = 0; message = nil; playing = Prefs.autoplay
        center = CGPoint(x: 0.5, y: 0.5)
        if Prefs.startActual { fit = false; scale = 1 } else { fit = true }
        schedule(); needsDisplay = true; onChange?()
    }
    func clear(_ msg: String?) { timer?.invalidate(); frames = []; message = msg; needsDisplay = true; onChange?() }
    private func schedule() {
        timer?.invalidate()
        guard frames.count > 1, playing else { return }
        timer = Timer.scheduledTimer(withTimeInterval: delays[frameIndex], repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { guard let s = self else { return }; s.frameIndex = (s.frameIndex + 1) % s.frames.count; s.needsDisplay = true; s.onChange?(); s.schedule() }
        }
    }
    func togglePlay() { playing.toggle(); schedule() }
    func step(_ n: Int) { guard frames.count > 1 else { return }; playing = false; timer?.invalidate(); frameIndex = (frameIndex + n + frames.count) % frames.count; needsDisplay = true; onChange?() }

    // MARK: vue
    func setScale(_ ns: CGFloat, anchor: CGPoint? = nil, user: Bool = true) {
        guard img != nil else { return }
        let s = size, os = currentScale / backing, nsc = min(max(ns, 0.02), 64), nps = nsc / backing
        let a = anchor ?? CGPoint(x: bounds.midX, y: bounds.midY)
        let vc = CGPoint(x: bounds.midX, y: bounds.midY)
        let px = (a.x - vc.x) / os + center.x * s.width, py = (a.y - vc.y) / os + center.y * s.height
        center = CGPoint(x: (px - (a.x - vc.x) / nps) / s.width, y: (py - (a.y - vc.y) / nps) / s.height)
        scale = nsc; fit = false; clampCenter(); changed(user)
    }
    func zoom(_ f: CGFloat, anchor: CGPoint? = nil) { setScale(currentScale * f, anchor: anchor) }
    func fitWindow(user: Bool = true) { fit = true; center = CGPoint(x: 0.5, y: 0.5); changed(user) }
    func actualSize() { center = fit ? CGPoint(x: 0.5, y: 0.5) : center; setScale(1) }
    func rotate(_ d: Int) { rot = (rot + d + 4) % 4; center = CGPoint(x: 0.5, y: 0.5); if !fit { fit = true }; changed(true) }
    func applyLinked(rel r: CGFloat, center c: CGPoint, fit f: Bool) {
        center = c; fit = f; if !f { scale = min(max(r * fitScale, 0.02), 64) }; clampCenter(); needsDisplay = true; onChange?()
    }
    private func clampCenter() { center.x = min(max(center.x, 0), 1); center.y = min(max(center.y, 0), 1) }
    private func changed(_ user: Bool) { needsDisplay = true; onChange?(); if user { onUserView?() } }
    override func setFrameSize(_ s: NSSize) { super.setFrameSize(s); onChange?() }

    // MARK: dessin
    override func draw(_ r: NSRect) {
        // En clair, le fond s'arrête à la vue : la barre de titre garde la surface claire de la fenêtre.
        Mat.canvasBackground().setFill(); (effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? r : r.intersection(bounds)).fill()
        guard let img = img, let ctx = NSGraphicsContext.current?.cgContext else { drawMessage(); return }
        let s = size, ps = currentScale / backing
        let vc = CGPoint(x: bounds.midX, y: bounds.midY)
        if Prefs.bg == 3 { drawChecker(vc, s, ps) }
        ctx.saveGState()
        ctx.translateBy(x: vc.x, y: vc.y); ctx.scaleBy(x: ps, y: ps); ctx.translateBy(x: -center.x * s.width, y: -center.y * s.height)
        ctx.translateBy(x: s.width / 2, y: s.height / 2); ctx.rotate(by: CGFloat(rot) * .pi / 2); ctx.scaleBy(x: 1, y: -1)
        ctx.interpolationQuality = currentScale < 1 ? .high : (currentScale >= 3 ? .none : .medium)
        let w = CGFloat(img.width), h = CGFloat(img.height)
        ctx.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        ctx.restoreGState()
    }
    private func drawChecker(_ vc: CGPoint, _ s: CGSize, _ ps: CGFloat) {
        let rect = CGRect(x: vc.x - center.x * s.width * ps, y: vc.y - center.y * s.height * ps, width: s.width * ps, height: s.height * ps).intersection(bounds)
        guard !rect.isNull else { return }
        let sq: CGFloat = 10
        NSColor(white: 0.85, alpha: 1).setFill(); rect.fill()
        NSColor(white: 0.7, alpha: 1).setFill()
        var y = rect.minY, row = 0
        while y < rect.maxY { var x = rect.minX + (row % 2 == 0 ? 0 : sq); while x < rect.maxX { CGRect(x: x, y: y, width: min(sq, rect.maxX - x), height: min(sq, rect.maxY - y)).fill(); x += sq * 2 }; y += sq; row += 1 }
    }
    private func drawMessage() {
        let text = message ?? (L.t("empty.title") + "\n\n" + L.t("empty.body"))
        let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineSpacing = 4
        let isEmpty = message == nil
        let parts = isEmpty ? [(L.t("empty.title"), NSFont.systemFont(ofSize: 24, weight: .bold), Mat.ink), (L.t("empty.body"), NSFont.systemFont(ofSize: 13), Mat.muted)] : [(text, NSFont.systemFont(ofSize: 15), Mat.muted)]
        let str = NSMutableAttributedString()
        for (i, part) in parts.enumerated() { str.append(NSAttributedString(string: part.0 + (i < parts.count - 1 ? "\n\n" : ""), attributes: [.font: part.1, .foregroundColor: part.2, .paragraphStyle: p])) }
        let bw = min(bounds.width - 80, 520), bh = str.boundingRect(with: NSSize(width: bw, height: 400), options: .usesLineFragmentOrigin).height
        let box = NSRect(x: bounds.midX - bw / 2, y: bounds.midY - bh / 2, width: bw, height: bh)
        if isEmpty {
            let r = box.insetBy(dx: -40, dy: -34)
            let path = NSBezierPath(roundedRect: r, xRadius: 14, yRadius: 14); path.lineWidth = 2; path.setLineDash([7, 5], count: 2, phase: 0)
            Mat.muted.withAlphaComponent(0.45).setStroke(); path.stroke()
        }
        str.draw(with: box, options: .usesLineFragmentOrigin)
    }

    // MARK: souris / clavier
    private func canPan() -> Bool { img != nil && !fit }
    override func mouseDown(with e: NSEvent) {
        window?.makeFirstResponder(self)
        if e.clickCount == 2 { if fit { actualSize() } else { fitWindow() } }
    }
    override func mouseDragged(with e: NSEvent) {
        guard canPan() else { return }
        let s = size, ps = currentScale / backing
        center.x -= e.deltaX / (ps * s.width); center.y -= e.deltaY / (ps * s.height)
        clampCenter(); changed(true)
    }
    override func resetCursorRects() { if canPan() { addCursorRect(bounds, cursor: .openHand) } }
    override func scrollWheel(with e: NSEvent) {
        guard img != nil else { return }
        let loc = convert(e.locationInWindow, from: nil)
        if e.modifierFlags.intersection([.command, .control, .option]).isEmpty == false || !e.hasPreciseScrollingDeltas {
            zoom(exp(e.scrollingDeltaY * (e.hasPreciseScrollingDeltas ? 0.01 : 0.05)), anchor: loc); return
        }
        guard canPan() else { return }
        let s = size, ps = currentScale / backing
        center.x -= e.scrollingDeltaX / (ps * s.width); center.y -= e.scrollingDeltaY / (ps * s.height)
        clampCenter(); changed(true)
    }
    override func magnify(with e: NSEvent) { zoom(1 + e.magnification, anchor: convert(e.locationInWindow, from: nil)) }
    override func keyDown(with e: NSEvent) {
        switch e.keyCode {
        case 123: onNavigate?(-1)
        case 124: onNavigate?(1)
        case 126, 116: onPage?(-1)
        case 125, 121: onPage?(1)
        case 115: onNavigate?(-100000)
        case 119: onNavigate?(100000)
        case 49: togglePlay()
        case 43: step(-1)
        case 47: step(1)
        default:
            switch e.charactersIgnoringModifiers ?? "" {
            case "+", "=": zoom(1.25)
            case "-": zoom(0.8)
            case "0": fitWindow()
            case "1": actualSize()
            default: super.keyDown(with: e)
            }
        }
    }

    // MARK: glisser-déposer
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation { .copy }
    override func performDragOperation(_ s: NSDraggingInfo) -> Bool {
        guard let urls = s.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], !urls.isEmpty else { return false }
        onDrop?(urls); return true
    }
}
