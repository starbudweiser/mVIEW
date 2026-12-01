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
        w.sable()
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
