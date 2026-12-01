// mVIEW — une fenêtre = une image avec son propre état (dossier, rang, zoom, position, rotation).
import AppKit
import PDFKit

@MainActor
final class PillView: NSView {
    let label = NSTextField(labelWithString: "")
    override init(frame f: NSRect) {
        super.init(frame: f); wantsLayer = true
        label.font = .systemFont(ofSize: 12, weight: .semibold); label.textColor = Mat.onInk; label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14), label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
                                     label.topAnchor.constraint(equalTo: topAnchor, constant: 5), label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -5)])
    }
    required init?(coder: NSCoder) { fatalError() }
    override func updateLayer() { layer?.backgroundColor = Mat.ink.withAlphaComponent(0.92).cgColor; layer?.cornerRadius = bounds.height / 2 }
    override func layout() { super.layout(); layer?.cornerRadius = bounds.height / 2 }
    override var wantsUpdateLayer: Bool { true }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
}

@MainActor
final class ViewerController: NSWindowController, NSWindowDelegate, NSToolbarDelegate {
    let canvas = CanvasView()
    let pill = PillView()
    let strip = ThumbStrip()
    private var stripH: NSLayoutConstraint!
    var items: [URL] = [], index = 0, page = 0
    var url: URL? { items.indices.contains(index) ? items[index] : nil }
    var info = FileInfo()
    private var gen = 0, needsSizing = true, dirStamp: Date?
    private var popover: NSPopover?
    private let fileLabel = NSTextField(labelWithString: L.t("win.none"))

    init() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 640), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        w.minSize = NSSize(width: 420, height: 320); w.isReleasedWhenClosed = false; w.backgroundColor = Mat.chrome; w.titlebarAppearsTransparent = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) != .darkAqua   // clair sable jusque dans la barre de titre
        w.title = "mVIEW"; w.titleVisibility = .hidden; w.tabbingMode = .disallowed   // nom affiché par l'élément « name » de la barre
        super.init(window: w)
        w.delegate = self
        let box = NSView(); canvas.translatesAutoresizingMaskIntoConstraints = false; pill.translatesAutoresizingMaskIntoConstraints = false
        strip.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(canvas); box.addSubview(strip); box.addSubview(pill); w.contentView = box
        stripH = strip.heightAnchor.constraint(equalToConstant: Prefs.thumbs ? 70 : 0)
        NSLayoutConstraint.activate([canvas.leadingAnchor.constraint(equalTo: box.leadingAnchor), canvas.trailingAnchor.constraint(equalTo: box.trailingAnchor),
                                     canvas.topAnchor.constraint(equalTo: box.topAnchor), canvas.bottomAnchor.constraint(equalTo: strip.topAnchor),
                                     strip.leadingAnchor.constraint(equalTo: box.leadingAnchor), strip.trailingAnchor.constraint(equalTo: box.trailingAnchor), strip.bottomAnchor.constraint(equalTo: box.bottomAnchor), stripH,
                                     pill.centerXAnchor.constraint(equalTo: box.centerXAnchor), pill.bottomAnchor.constraint(equalTo: canvas.bottomAnchor, constant: -14)])
        strip.onSelect = { [weak self] i in guard let s = self, s.items.indices.contains(i) else { return }; s.index = i; s.load() }
        NotificationCenter.default.addObserver(forName: Prefs.changed, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.applyStrip() } }
        pill.isHidden = true
        canvas.onChange = { [weak self] in self?.updatePill() }
        canvas.onUserView = { [weak self] in guard let s = self else { return }; WindowManager.shared.broadcast(from: s) }
        canvas.onNavigate = { [weak self] d in self?.navigate(d) }
        canvas.onPage = { [weak self] d in self?.turnPage(d) }
        canvas.onDrop = { [weak self] urls in self?.open(urls[0]) }
        let tb = NSToolbar(identifier: "mview.viewer"); tb.delegate = self; tb.displayMode = .iconOnly; tb.allowsUserCustomization = false
        w.toolbar = tb; w.toolbarStyle = .unified
        w.makeFirstResponder(canvas)
        canvas.clear(nil)
    }
    required init?(coder: NSCoder) { fatalError() }

    // MARK: ouverture / navigation
    func open(_ target: URL) {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: target.path, isDirectory: &isDir)
        let dir = isDir.boolValue ? target : target.deletingLastPathComponent()
        items = Decoder.list(dir: dir)
        dirStamp = (try? dir.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        if isDir.boolValue { index = 0 }
        else if let i = items.firstIndex(where: { $0.standardizedFileURL.path == target.standardizedFileURL.path }) { index = i }
        else { items.insert(target, at: 0); index = 0 }
        load()
    }
    func navigate(_ d: Int) {
        guard items.count > 1 else { return }
        if abs(d) >= 100000 { index = d < 0 ? 0 : items.count - 1 } else { index = (index + d + items.count) % items.count }
        load()
    }
    func turnPage(_ d: Int) {
        guard info.pages > 1 else { return }
        let np = min(max(page + d, 0), info.pages - 1); guard np != page else { return }
        page = np; load(keepPage: true)
    }
    func load(keepPage: Bool = false) {
        guard let u = url else { return }
        if !keepPage { page = 0 }
        gen += 1; let g = gen, p = page
        window?.title = u.lastPathComponent; window?.representedURL = u; fileLabel.stringValue = u.lastPathComponent; fileLabel.toolTip = u.path
        let apply: (Decoded?) -> Void = { [weak self] d in
            guard let s = self, s.gen == g else { return }
            guard let d = d else { s.canvas.clear(L.t("err.open")); s.pill.isHidden = true; return }
            s.info = d.info; s.canvas.show(d); s.sizeWindowIfNeeded(); s.updatePill(); s.applyStrip()
        }
        if u.pathExtension.lowercased() == "pdf" { apply(Decoder.decode(u, page: p)) }
        else { DispatchQueue.global(qos: .userInitiated).async { let d = Decoder.decode(u, page: p); DispatchQueue.main.async { MainActor.assumeIsolated { apply(d) } } } }
    }
    private func sizeWindowIfNeeded() {
        guard needsSizing, let w = window, let scr = (w.screen ?? NSScreen.main)?.visibleFrame else { return }
        needsSizing = false
        let s = canvas.size, b = max(w.backingScaleFactor, 1)
        let cw = min(max(s.width / b, 480), scr.width * 0.8), ch = min(max(s.height / b, 360), scr.height * 0.8 - 60)
        let ratio = min(cw / max(s.width / b, 1), ch / max(s.height / b, 1), 1)
        let fw = max(480, s.width / b * ratio), fh = max(360, s.height / b * ratio)
        w.setContentSize(NSSize(width: fw, height: fh))
        if w.frame.minX < scr.minX || w.frame.maxX > scr.maxX || w.frame.minY < scr.minY { w.center() }
    }
    func applyStrip() { stripH.constant = Prefs.thumbs ? 70 : 0; strip.isHidden = !Prefs.thumbs; strip.set(urls: items, selected: index) }
    func updatePill() {
        guard canvas.img != nil else { pill.isHidden = true; return }
        let pct = Int((canvas.currentScale * 100).rounded())
        var parts = [info.name, "\(index + 1) / \(max(items.count, 1))"]
        if info.pages > 1 { parts.insert(L.t("pill.page", page + 1, info.pages), at: 1) }
        if canvas.frames.count > 1 { parts.append("\(canvas.frameIndex + 1) / \(canvas.frames.count)") }
        parts.append(canvas.fit ? L.t("pill.fit", pct) : L.t("pill.zoom", pct))
        pill.label.stringValue = parts.joined(separator: "  •  "); pill.isHidden = false
    }

    // MARK: actions
    func showInfo(_ sender: NSView?) {
        guard canvas.img != nil else { return }
        if let p = popover, p.isShown { p.close(); return }
        let rows: [(String, String)] = [(L.t("info.name"), info.name),
            (L.t("info.size"), ByteCountFormatter.string(fromByteCount: info.bytes, countStyle: .file)),
            (L.t("info.dims"), "\(info.width) × \(info.height)"), (L.t("info.format"), info.format)]
            + (info.profile.isEmpty ? [] : [(L.t("info.profile"), info.profile)])
            + (info.pages > 1 ? [(L.t("info.pages"), "\(info.pages)")] : []) + (info.frames > 1 ? [(L.t("info.frames"), "\(info.frames)")] : [])
            + [(L.t("info.modified"), info.modified.map { L.date($0) } ?? "—")]
        let grid = NSGridView(views: rows.map { r in
            let a = NSTextField(labelWithString: r.0); a.textColor = Mat.muted; a.font = .systemFont(ofSize: 12)
            let b = NSTextField(labelWithString: r.1); b.font = .systemFont(ofSize: 12, weight: .medium); b.lineBreakMode = .byTruncatingMiddle; b.maximumNumberOfLines = 1
            return [a, b] })
        grid.rowSpacing = 6; grid.columnSpacing = 18; grid.column(at: 0).xPlacement = .leading
        let v = NSView(); grid.translatesAutoresizingMaskIntoConstraints = false; v.addSubview(grid)
        NSLayoutConstraint.activate([grid.leadingAnchor.constraint(equalTo: v.leadingAnchor, constant: 16), grid.trailingAnchor.constraint(equalTo: v.trailingAnchor, constant: -16),
                                    grid.topAnchor.constraint(equalTo: v.topAnchor, constant: 14), grid.bottomAnchor.constraint(equalTo: v.bottomAnchor, constant: -14), grid.widthAnchor.constraint(lessThanOrEqualToConstant: 330)])
        let vc = NSViewController(); vc.view = v
        let p = NSPopover(); p.contentViewController = vc; p.behavior = .transient; popover = p
        p.show(relativeTo: canvas.bounds.insetBy(dx: canvas.bounds.width / 2 - 1, dy: 0), of: canvas, preferredEdge: .minY)
    }
    func printImage() {
        guard let cg = canvas.img, let w = window else { return }
        let ns = NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
        let iv = NSImageView(frame: NSRect(x: 0, y: 0, width: 540, height: 540 * CGFloat(cg.height) / CGFloat(cg.width))); iv.image = ns; iv.imageScaling = .scaleProportionallyUpOrDown
        NSPrintOperation(view: iv).runModal(for: w, delegate: nil, didRun: nil, contextInfo: nil)
    }
    func reveal() { if let u = url { NSWorkspace.shared.activateFileViewerSelecting([u]) } }
    @objc func tbPrev() { navigate(-1) }
    @objc func tbNext() { navigate(1) }
    @objc func tbZoomOut() { canvas.zoom(0.8) }
    @objc func tbFit() { canvas.fitWindow() }
    @objc func tbZoomIn() { canvas.zoom(1.25) }
    @objc func tbRotL() { canvas.rotate(-1) }
    @objc func tbRotR() { canvas.rotate(1) }
    @objc func tbInfo(_ s: Any?) { showInfo(nil) }
    @objc func tbPrint() { printImage() }

    // MARK: barre d'outils
    private static let ids: [(String, String, String, String, Selector)] = [
        ("prev", "chevron.left", "nav.prev", "", #selector(tbPrev)), ("next", "chevron.right", "nav.next", "", #selector(tbNext)),
        ("zout", "minus.magnifyingglass", "tb.zoomOut", "", #selector(tbZoomOut)), ("fit", "arrow.up.left.and.arrow.down.right", "tb.fit", "", #selector(tbFit)), ("zin", "plus.magnifyingglass", "tb.zoomIn", "", #selector(tbZoomIn)),
        ("rotl", "rotate.left", "tb.rotL", "", #selector(tbRotL)), ("rotr", "rotate.right", "tb.rotR", "", #selector(tbRotR)),
        ("info", "info.circle", "tb.info", "", #selector(tbInfo(_:))), ("print", "printer", "tb.print", "", #selector(tbPrint))]
    /// Nom de l'application (« m » orange) et, dessous, le fichier affiché.
    private func nameItem(_ id: NSToolbarItem.Identifier) -> NSToolbarItem {
        let name = NSTextField(labelWithAttributedString: Mat.name(size: 13))
        fileLabel.font = .systemFont(ofSize: 11); fileLabel.textColor = Mat.muted; fileLabel.lineBreakMode = .byTruncatingMiddle
        fileLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let stack = NSStackView(views: [name, fileLabel])
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 0
        stack.edgeInsets = NSEdgeInsets(top: 0, left: 4, bottom: 0, right: 12)
        stack.widthAnchor.constraint(lessThanOrEqualToConstant: 240).isActive = true
        let it = NSToolbarItem(itemIdentifier: id)
        it.view = stack; it.label = "mVIEW"; it.isBordered = false; it.visibilityPriority = .high
        return it
    }
    func toolbarDefaultItemIdentifiers(_ t: NSToolbar) -> [NSToolbarItem.Identifier] {
        let n = { NSToolbarItem.Identifier($0) }
        return [n("name"), n("prev"), n("next"), .flexibleSpace, n("zout"), n("fit"), n("zin"), n("rotl"), n("rotr"), n("info"), n("print")]
    }
    func toolbarAllowedItemIdentifiers(_ t: NSToolbar) -> [NSToolbarItem.Identifier] { toolbarDefaultItemIdentifiers(t) }
    func toolbar(_ t: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier, willBeInsertedIntoToolbar: Bool) -> NSToolbarItem? {
        if id.rawValue == "name" { return nameItem(id) }
        guard let d = Self.ids.first(where: { $0.0 == id.rawValue }) else { return nil }
        let it = NSToolbarItem(itemIdentifier: id)
        it.image = NSImage(systemSymbolName: d.1, accessibilityDescription: L.t(d.2)); it.label = L.t(d.2); it.toolTip = L.t(d.2)
        it.target = self; it.action = d.4; it.isBordered = true
        return it
    }

    // MARK: fenêtre
    func windowDidBecomeKey(_ n: Notification) {
        guard let u = url else { return }
        let dir = u.deletingLastPathComponent()
        let st = (try? dir.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
        if st != dirStamp, items.count > 1 || st != nil {
            dirStamp = st; let cur = u; items = Decoder.list(dir: dir)
            if let i = items.firstIndex(of: cur) { index = i } else if items.isEmpty { items = [cur]; index = 0 }
            updatePill()
        }
    }
    func windowWillClose(_ n: Notification) { WindowManager.shared.remove(self) }
}
