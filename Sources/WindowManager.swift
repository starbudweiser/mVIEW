// mVIEW — registre des fenêtres : ouverture, duplication, mosaïque, liaison du zoom.
import AppKit

@MainActor
final class WindowManager {
    static let shared = WindowManager()
    private(set) var controllers: [ViewerController] = []
    var linked = false
    private var broadcasting = false

    var current: ViewerController? { (NSApp.keyWindow?.windowController as? ViewerController) ?? controllers.last }

    @discardableResult
    func newWindow() -> ViewerController {
        let c = ViewerController(); controllers.append(c)
        if let key = NSApp.keyWindow, key.windowController is ViewerController {
            let f = key.frame; c.window?.setFrameTopLeftPoint(NSPoint(x: f.minX + 28, y: f.maxY - 28))
        } else { c.window?.center() }
        if AppDelegate.quiet { c.window?.orderBack(nil) } else { c.showWindow(nil) }
        return c
    }
    func open(_ url: URL, inNewWindow: Bool = true) {
        if !inNewWindow, let c = current { c.open(url); return }
        if let c = controllers.first(where: { $0.url == nil }) { c.open(url); c.window?.makeKeyAndOrderFront(nil); return }
        newWindow().open(url)
    }
    func duplicate() {
        guard let c = current, let u = c.url else { return }
        let n = ViewerController(); controllers.append(n)
        n.window?.setFrame(c.window!.frame.offsetBy(dx: 30, dy: -30), display: false)
        n.items = c.items; n.index = c.index; n.showWindow(nil); n.load()
    }
    func remove(_ c: ViewerController) { controllers.removeAll { $0 === c } }

    func broadcast(from s: ViewerController) {
        guard linked, !broadcasting else { return }
        broadcasting = true; defer { broadcasting = false }
        for c in controllers where c !== s && c.canvas.img != nil {
            c.canvas.applyLinked(rel: s.canvas.rel, center: s.canvas.center, fit: s.canvas.fit)
        }
    }
    func toggleLink() { linked.toggle(); if linked, let c = current { broadcast(from: c) } }

    func arrange(sideBySide: Bool) {
        let ws = controllers.compactMap { $0.window }.filter { $0.isVisible && !$0.isMiniaturized }
        guard !ws.isEmpty, let scr = (NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame else { return }
        let n = ws.count
        let cols = sideBySide ? (n <= 4 ? n : Int(ceil(Double(n) / 2))) : Int(ceil(sqrt(Double(n))))
        let rows = Int(ceil(Double(n) / Double(cols)))
        let cw = scr.width / CGFloat(cols), ch = scr.height / CGFloat(rows)
        for (i, w) in ws.enumerated() {
            let r = i / cols, c = i % cols
            w.setFrame(NSRect(x: scr.minX + CGFloat(c) * cw, y: scr.maxY - CGFloat(r + 1) * ch, width: cw, height: ch), display: true, animate: true)
        }
    }
}
