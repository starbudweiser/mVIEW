// mVIEW — préférences et couleurs Flat Mat.
import AppKit

enum Prefs {
    static let changed = Notification.Name("mview.prefs.changed")
    private static let d = UserDefaults.standard
    static var bg: Int { get { d.integer(forKey: "bg") } set { d.set(newValue, forKey: "bg"); post() } }          // 0 auto, 1 clair, 2 sombre, 3 damier
    static var sort: Int { get { d.integer(forKey: "sort") } set { d.set(newValue, forKey: "sort"); post() } }    // 0 nom, 1 date, 2 taille
    static var startActual: Bool { get { d.bool(forKey: "startActual") } set { d.set(newValue, forKey: "startActual"); post() } }
    static var autoplay: Bool { get { d.object(forKey: "autoplay") as? Bool ?? true } set { d.set(newValue, forKey: "autoplay"); post() } }
    static var multi: Bool { get { d.object(forKey: "multi") as? Bool ?? true } set { d.set(newValue, forKey: "multi"); post() } }
    static var thumbs: Bool { get { d.object(forKey: "thumbs") as? Bool ?? true } set { d.set(newValue, forKey: "thumbs"); post() } }
    static var quitOnClose: Bool { get { d.object(forKey: "quitOnClose") as? Bool ?? true } set { d.set(newValue, forKey: "quitOnClose"); post() } }
    private static func post() { NotificationCenter.default.post(name: changed, object: nil) }
}

func dyn(_ light: UInt32, _ dark: UInt32) -> NSColor {
    func c(_ v: UInt32) -> NSColor { NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1) }
    return NSColor(name: nil) { $0.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? c(dark) : c(light) }
}

enum Mat {
    static let window = dyn(0xf4f1ec, 0x1f1e1c)
    static let canvas = dyn(0xebe6de, 0x171614)
    static let ink = dyn(0x26231e, 0xf1ede6)
    static let onInk = dyn(0xf4f1ec, 0x1f1e1c)
    static let muted = dyn(0x7b756a, 0x9a9488)
    static let accent = dyn(0xd9622b, 0xf08a52)   // « m » orange
    static func canvasBackground() -> NSColor {
        switch Prefs.bg { case 1: return NSColor(srgbRed: 0.922, green: 0.902, blue: 0.871, alpha: 1)
        case 2: return NSColor(srgbRed: 0.09, green: 0.086, blue: 0.078, alpha: 1)
        default: return canvas }
    }
    static func name(size: CGFloat, bold: Bool = true) -> NSAttributedString {
        let f = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        let s = NSMutableAttributedString(string: "mVIEW", attributes: [.font: f, .foregroundColor: NSColor.labelColor])
        s.addAttribute(.foregroundColor, value: accent, range: NSRange(location: 0, length: 1))
        return s
    }
}
