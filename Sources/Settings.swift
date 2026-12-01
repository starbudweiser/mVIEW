// mVIEW — fenêtre de réglages (Général, Associations de fichiers, Mises à jour).
import AppKit
import CoreServices
import UniformTypeIdentifiers

@MainActor
private final class Act: NSObject {
    let run: (Int) -> Void
    init(_ r: @escaping (Int) -> Void) { run = r }
    @objc func seg(_ s: NSSegmentedControl) { run(s.selectedSegment) }
    @objc func chk(_ b: NSButton) { run(b.state == .on ? 1 : 0) }
}

@MainActor
private final class AssocModel: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    struct Row { let ext: String; let label: String; let type: UTType; var selected: Bool; var current: String; var mine: Bool }
    static let exts: [(String, String, Bool)] = [
        ("jpg", "JPEG", true), ("jpeg", "JPEG", true), ("png", "PNG", true), ("gif", "GIF", true), ("webp", "WebP", true),
        ("heic", "HEIC", true), ("heif", "HEIF", true), ("tif", "TIFF", true), ("tiff", "TIFF", true), ("bmp", "BMP", true),
        ("ico", "ICO", true), ("icns", "ICNS", true), ("jp2", "JPEG 2000", true), ("avif", "AVIF", true), ("jxl", "JPEG XL", true),
        ("dng", "RAW · DNG", true), ("cr2", "RAW · Canon", true), ("cr3", "RAW · Canon", true), ("nef", "RAW · Nikon", true), ("arw", "RAW · Sony", true),
        ("orf", "RAW · Olympus", true), ("rw2", "RAW · Panasonic", true), ("raf", "RAW · Fujifilm", true),
        ("pdf", "PDF", false), ("sketch", "Sketch", false)]
    var rows: [Row] = []
    var table: NSTableView?
    private let key = "assocSel"

    override init() {
        super.init()
        let saved = UserDefaults.standard.array(forKey: key) as? [String]
        rows = Self.exts.compactMap { e in
            guard let t = UTType(filenameExtension: e.0) else { return nil }
            return Row(ext: e.0, label: e.1, type: t, selected: saved.map { $0.contains(e.0) } ?? e.2, current: "", mine: false)
        }
        refresh(reload: false)
    }
    func refresh(reload: Bool = true) {
        for i in rows.indices {
            if let u = NSWorkspace.shared.urlForApplication(toOpen: rows[i].type) {
                rows[i].current = FileManager.default.displayName(atPath: u.path).replacingOccurrences(of: ".app", with: "")
                rows[i].mine = u.standardizedFileURL.path == Bundle.main.bundleURL.standardizedFileURL.path
            } else { rows[i].current = "—"; rows[i].mine = false }
        }
        if reload { table?.reloadData() }
    }
    func save() { UserDefaults.standard.set(rows.filter { $0.selected }.map { $0.ext }, forKey: key) }
    func setAll(_ f: (Row) -> Bool) { for i in rows.indices { rows[i].selected = f(rows[i]) }; save(); table?.reloadData() }

    func numberOfRows(in t: NSTableView) -> Int { rows.count }
    func tableView(_ t: NSTableView, viewFor col: NSTableColumn?, row: Int) -> NSView? {
        let r = rows[row]
        switch col?.identifier.rawValue {
        case "sel":
            let b = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggle(_:))); b.state = r.selected ? .on : .off; b.tag = row; return b
        case "ext":
            let f = NSTextField(labelWithString: ""); f.attributedStringValue = NSAttributedString(string: ".\(r.ext)", attributes: [.font: NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.labelColor]); return f
        case "kind":
            let f = NSTextField(labelWithString: r.label); f.textColor = Mat.muted; f.font = .systemFont(ofSize: 12); return f
        default:
            let f = NSTextField(labelWithString: r.mine ? "mVIEW ✓" : r.current)
            f.font = .systemFont(ofSize: 12, weight: r.mine ? .semibold : .regular); f.textColor = r.mine ? Mat.accent : .labelColor; return f
        }
    }
    @objc func toggle(_ b: NSButton) { rows[b.tag].selected = b.state == .on; save() }
}

@MainActor
enum SettingsWindow {
    private static var window: NSWindow?
    private static var keep: [AnyObject] = []
    private static var updLabel: NSTextField?
    private static let model = AssocModel()
    static var selectedTab = 0
    static var pickTab: ((Int) -> Void)?

    static func show() {
        if window == nil { window = make() }
        model.refresh()
        window?.center(); window?.makeKeyAndOrderFront(nil)
    }

    // MARK: briques
    private static func act(_ f: @escaping (Int) -> Void) -> Act { let a = Act(f); keep.append(a); return a }
    private static func seg(_ labels: [String], _ cur: Int, _ set: @escaping (Int) -> Void) -> NSView {
        let s = NSSegmentedControl(labels: labels, trackingMode: .selectOne, target: nil, action: nil); s.selectedSegment = cur
        let a = act(set); s.target = a; s.action = #selector(Act.seg(_:)); return s
    }
    private static func check(_ title: String, _ on: Bool, _ set: @escaping (Bool) -> Void) -> NSButton {
        let c = NSButton(checkboxWithTitle: title, target: nil, action: nil); c.state = on ? .on : .off
        let a = act { set($0 == 1) }; c.target = a; c.action = #selector(Act.chk(_:)); return c
    }
    private static func button(_ title: String, primary: Bool = false, _ run: @escaping () -> Void) -> NSButton {
        let b = NSButton(title: title, target: nil, action: nil); b.bezelStyle = .rounded; if primary { b.keyEquivalent = "\r" }
        let a = act { _ in run() }; b.target = a; b.action = #selector(Act.chk(_:)); return b
    }
    private static func label(_ t: String, muted: Bool = false, size: CGFloat = 13, bold: Bool = false) -> NSTextField {
        let f = NSTextField(wrappingLabelWithString: t); f.font = bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size); f.textColor = muted ? Mat.muted : .labelColor; f.isSelectable = false; return f
    }
    private static func header(_ t: String) -> NSTextField { label(t.uppercased(), muted: true, size: 11, bold: true) }

    /// Colonne d'étiquettes à droite, contrôles à gauche, sections titrées.
    private static func form(_ blocks: [(title: String?, rows: [(String?, NSView, String?)])]) -> NSView {
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 12
        for (bi, b) in blocks.enumerated() {
            if let t = b.title { if bi > 0 { stack.setCustomSpacing(22, after: stack.views.last!) }; stack.addArrangedSubview(header(t)); stack.setCustomSpacing(10, after: stack.views.last!) }
            for r in b.rows {
                let line = NSStackView(); line.orientation = .horizontal; line.alignment = .firstBaseline; line.spacing = 14
                let l = label(r.0 ?? "", size: 13); l.alignment = .right; l.widthAnchor.constraint(equalToConstant: 150).isActive = true
                let col = NSStackView(views: [r.1]); col.orientation = .vertical; col.alignment = .leading; col.spacing = 3
                if let h = r.2 { let hl = label(h, muted: true, size: 11); hl.preferredMaxLayoutWidth = 330; col.addArrangedSubview(hl) }
                line.addArrangedSubview(l); line.addArrangedSubview(col); stack.addArrangedSubview(line)
            }
        }
        let box = NSView(); stack.translatesAutoresizingMaskIntoConstraints = false; box.addSubview(stack)
        NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 28), stack.topAnchor.constraint(equalTo: box.topAnchor, constant: 22),
                                     stack.trailingAnchor.constraint(lessThanOrEqualTo: box.trailingAnchor, constant: -28)])
        return box
    }

    // MARK: onglets
    private static func general() -> NSView {
        form([
            (L.t("set.sec.image"), [
                (L.t("set.bg"), seg([L.t("bg.auto"), L.t("bg.light"), L.t("bg.dark"), L.t("bg.checker")], Prefs.bg) { Prefs.bg = $0 }, nil),
                (L.t("set.zoom"), seg([L.t("zoom.fit"), L.t("zoom.actual")], Prefs.startActual ? 1 : 0) { Prefs.startActual = $0 == 1 }, nil),
                (nil, check(L.t("set.autoplay"), Prefs.autoplay) { Prefs.autoplay = $0 }, L.t("set.autoplay.hint")),
                (nil, check(L.t("set.thumbs"), Prefs.thumbs) { Prefs.thumbs = $0 }, L.t("set.thumbs.hint"))]),
            (L.t("set.sec.folder"), [
                (L.t("set.sort"), seg([L.t("sort.name"), L.t("sort.date"), L.t("sort.size")], Prefs.sort) { Prefs.sort = $0 }, nil),
                (nil, check(L.t("set.multi"), Prefs.multi) { Prefs.multi = $0 }, L.t("set.multi.hint")),
                (nil, check(L.t("set.quit"), Prefs.quitOnClose) { Prefs.quitOnClose = $0 }, L.t("set.quit.hint"))])])
    }

    private static func assoc() -> NSView {
        let intro = label(L.t("assoc.intro"), muted: true, size: 12); intro.preferredMaxLayoutWidth = 500
        let t = NSTableView(); t.rowHeight = 24; t.headerView = nil; t.usesAlternatingRowBackgroundColors = true; t.selectionHighlightStyle = .none
        for (id, w) in [("sel", 30.0), ("ext", 80.0), ("kind", 130.0), ("cur", 250.0)] { let c = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id)); c.width = w; t.addTableColumn(c) }
        t.dataSource = model; t.delegate = model; model.table = t
        let sc = NSScrollView(); sc.documentView = t; sc.hasVerticalScroller = true; sc.borderType = .lineBorder
        let status = label("", muted: true, size: 12)
        let all = button(L.t("assoc.all")) { model.setAll { _ in true } }
        let imgs = button(L.t("assoc.images")) { model.setAll { $0.ext != "pdf" && $0.ext != "sketch" } }
        let none = button(L.t("assoc.none")) { model.setAll { _ in false } }
        let apply = button(L.t("assoc.apply"), primary: true) {
            let sel = model.rows.filter { $0.selected }; guard !sel.isEmpty else { return }
            status.stringValue = L.t("assoc.working")
            // Pas de boîte de dialogue par format : LaunchServices change le lecteur par défaut en une fois (comme duti).
            var seen = Set<String>(); var failed: [UTType] = []
            for r in sel where seen.insert(r.type.identifier).inserted {
                _ = LSSetDefaultRoleHandlerForContentType(r.type.identifier as CFString, .all, (Bundle.main.bundleIdentifier ?? "") as CFString)
            }
            Thread.sleep(forTimeInterval: 0.4)   // si la méthode silencieuse n'a pas pris, repli sur l'API système (une confirmation par format)
            for r in sel where seen.contains(r.type.identifier) {
                let cur = NSWorkspace.shared.urlForApplication(toOpen: r.type)?.standardizedFileURL.path
                if cur != Bundle.main.bundleURL.standardizedFileURL.path, !failed.contains(r.type) { failed.append(r.type) }
            }
            let group = DispatchGroup(); final class Counter: @unchecked Sendable { var n = 0 }; let errs = Counter()
            for t in failed { group.enter(); NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpen: t) { e in if e != nil { errs.n += 1 }; group.leave() } }
            group.notify(queue: .main) { MainActor.assumeIsolated { model.refresh(); status.stringValue = errs.n == 0 ? L.t("assoc.done", sel.count) : L.t("assoc.partial", errs.n) } }
        }
        let bar = NSStackView(views: [all, imgs, none, NSView(), apply]); bar.orientation = .horizontal; bar.spacing = 8; bar.distribution = .fill
        let v = NSStackView(views: [intro, sc, bar, status]); v.orientation = .vertical; v.alignment = .leading; v.spacing = 12; v.translatesAutoresizingMaskIntoConstraints = false
        let box = NSView(); box.addSubview(v)
        NSLayoutConstraint.activate([v.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 28), v.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -28),
                                     v.topAnchor.constraint(equalTo: box.topAnchor, constant: 20), v.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -16),
                                     sc.widthAnchor.constraint(equalTo: v.widthAnchor), bar.widthAnchor.constraint(equalTo: v.widthAnchor), sc.heightAnchor.constraint(greaterThanOrEqualToConstant: 250)])
        return box
    }

    private static func updates() -> NSView {
        let l = label(updText(), muted: true, size: 12); l.preferredMaxLayoutWidth = 330; updLabel = l
        NotificationCenter.default.addObserver(forName: Updater.changed, object: nil, queue: .main) { _ in MainActor.assumeIsolated { updLabel?.stringValue = updText() } }
        return form([(L.t("upd.title"), [
            (nil, check(L.t("upd.auto"), Updater.shared.autoUpdate) { Updater.shared.autoUpdate = $0 }, L.t("upd.auto.hint")),
            (nil, button(L.t("upd.check")) { Task { await Updater.shared.check() } }, nil),
            (nil, l, nil)])])
    }
    private static func updText() -> String {
        let u = Updater.shared
        if Updater.isDevBuild { return L.t("upd.dev", u.currentVersion) }
        switch u.state {
        case .idle: return L.t("upd.version", u.currentVersion)
        case .checking: return L.t("upd.checking")
        case .upToDate: return L.t("upd.uptodate", u.currentVersion)
        case .available(let v): return L.t("upd.available", v)
        case .downloading: return L.t("upd.downloading")
        case .failed(let e): return L.t("upd.failed", e)
        }
    }

    private static func make() -> NSWindow {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 470), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false; w.title = L.t("set.title"); w.backgroundColor = Mat.window; w.titlebarAppearsTransparent = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) != .darkAqua   // clair sable jusque dans la barre de titre
        let views = [general(), assoc(), updates()]
        let container = NSView(); container.translatesAutoresizingMaskIntoConstraints = false
        func pick(_ i: Int) {
            container.subviews.forEach { $0.removeFromSuperview() }
            let v = views[i]; v.translatesAutoresizingMaskIntoConstraints = false; container.addSubview(v)
            NSLayoutConstraint.activate([v.leadingAnchor.constraint(equalTo: container.leadingAnchor), v.trailingAnchor.constraint(equalTo: container.trailingAnchor), v.topAnchor.constraint(equalTo: container.topAnchor), v.bottomAnchor.constraint(equalTo: container.bottomAnchor)])
            selectedTab = i
        }
        let tabs = seg([L.t("set.tab.general"), L.t("set.tab.assoc"), L.t("set.tab.update")], 0) { pick($0) }
        tabs.translatesAutoresizingMaskIntoConstraints = false
        let root = NSView(); root.addSubview(tabs); root.addSubview(container)
        NSLayoutConstraint.activate([tabs.centerXAnchor.constraint(equalTo: root.centerXAnchor), tabs.topAnchor.constraint(equalTo: root.topAnchor, constant: 16),
                                     container.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 8), container.leadingAnchor.constraint(equalTo: root.leadingAnchor),
                                     container.trailingAnchor.constraint(equalTo: root.trailingAnchor), container.bottomAnchor.constraint(equalTo: root.bottomAnchor)])
        w.contentView = root; pick(0)
        pickTab = { i in (tabs as? NSSegmentedControl)?.selectedSegment = i; pick(i) }
        return w
    }
}
