// mVIEW — fenêtre « À propos » (modèle Socle) et réglages.
import AppKit

@MainActor
enum About {
    private static var window: NSWindow?
    static func show() {
        if window == nil { window = make() }
        window?.center(); window?.makeKeyAndOrderFront(nil)
    }
    private static func label(_ t: String, size: CGFloat, color: NSColor = .labelColor, bold: Bool = false) -> NSTextField {
        let f = NSTextField(labelWithString: t); f.font = bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size); f.textColor = color; f.alignment = .center; return f
    }
    private static func make() -> NSWindow {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 300), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false; w.backgroundColor = Mat.window; w.title = L.t("menu.about")
        let icon = NSImageView(image: NSApp.applicationIconImage); icon.widthAnchor.constraint(equalToConstant: 84).isActive = true; icon.heightAnchor.constraint(equalToConstant: 84).isActive = true
        let name = label("", size: 20); name.attributedStringValue = Mat.name(size: 22); name.alignment = .center
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let stack = NSStackView(views: [icon, name, label(L.t("app.tagline"), size: 12, color: Mat.muted), label(L.t("about.version", v) + " · " + L.t("about.group"), size: 11, color: Mat.muted), label(L.t("about.by"), size: 11, color: Mat.muted)])
        stack.orientation = .vertical; stack.spacing = 8; stack.alignment = .centerX; stack.translatesAutoresizingMaskIntoConstraints = false
        stack.setCustomSpacing(14, after: icon)
        let box = NSView(); box.addSubview(stack); w.contentView = box
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: box.centerXAnchor), stack.centerYAnchor.constraint(equalTo: box.centerYAnchor)])
        return w
    }
}

@MainActor
enum SettingsWindow {
    private static var window: NSWindow?
    private static var keep: [AnyObject] = []
    static func show() {
        if window == nil { window = make() }
        window?.center(); window?.makeKeyAndOrderFront(nil)
    }
    private final class Box: NSObject {
        let set: (Int) -> Void
        init(_ s: @escaping (Int) -> Void) { set = s }
        @objc func seg(_ s: NSSegmentedControl) { set(s.selectedSegment) }
        @objc func chk(_ b: NSButton) { set(b.state == .on ? 1 : 0) }
    }
    private static func segRow(_ title: String, _ labels: [String], _ cur: Int, _ set: @escaping (Int) -> Void) -> [NSView] {
        let s = NSSegmentedControl(labels: labels, trackingMode: .selectOne, target: nil, action: nil); s.selectedSegment = cur
        let b = Box(set); s.target = b; s.action = #selector(Box.seg(_:)); keep.append(b)
        return [NSTextField(labelWithString: title), s]
    }
    private static func chkRow(_ title: String, _ on: Bool, _ set: @escaping (Bool) -> Void) -> [NSView] {
        let c = NSButton(checkboxWithTitle: title, target: nil, action: nil); c.state = on ? .on : .off
        let b = Box { set($0 == 1) }; c.target = b; c.action = #selector(Box.chk(_:)); keep.append(b)
        return [NSView(), c]
    }
    private static func make() -> NSWindow {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 540, height: 240), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false; w.title = L.t("set.title"); w.backgroundColor = Mat.window
        let rows: [[NSView]] = [
            segRow(L.t("set.bg"), [L.t("bg.auto"), L.t("bg.light"), L.t("bg.dark"), L.t("bg.checker")], Prefs.bg) { Prefs.bg = $0 },
            segRow(L.t("set.sort"), [L.t("sort.name"), L.t("sort.date"), L.t("sort.size")], Prefs.sort) { Prefs.sort = $0 },
            segRow(L.t("set.zoom"), [L.t("zoom.fit"), L.t("zoom.actual")], Prefs.startActual ? 1 : 0) { Prefs.startActual = $0 == 1 },
            chkRow(L.t("set.autoplay"), Prefs.autoplay) { Prefs.autoplay = $0 },
            chkRow(L.t("set.multi"), Prefs.multi) { Prefs.multi = $0 }]
        let grid = NSGridView(views: rows); grid.rowSpacing = 14; grid.columnSpacing = 20; grid.column(at: 0).xPlacement = .trailing; grid.translatesAutoresizingMaskIntoConstraints = false
        let box = NSView(); box.addSubview(grid); w.contentView = box
        NSLayoutConstraint.activate([grid.centerXAnchor.constraint(equalTo: box.centerXAnchor), grid.centerYAnchor.constraint(equalTo: box.centerYAnchor)])
        return w
    }
}
