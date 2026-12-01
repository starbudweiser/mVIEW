// mVIEW — point d'entrée, menus.
import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    static func main() {
        let app = NSApplication.shared
        let d = AppDelegate(); app.delegate = d
        app.setActivationPolicy(quiet ? .accessory : .regular)
        app.run()
    }
    /// MVIEW_QUIET=1 : lancement discret pour les essais (aucune fenêtre au premier plan, pas de prise de focus).
    nonisolated static let quiet = ProcessInfo.processInfo.environment["MVIEW_QUIET"] != nil
    private var openedByFile = false
    private let wm = WindowManager.shared

    func applicationDidFinishLaunching(_ n: Notification) {
        buildMenus()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [self] in if !openedByFile && wm.controllers.isEmpty { wm.newWindow() } }
        if !Self.quiet { NSApp.activate(ignoringOtherApps: true) }
        let restore = UserDefaults.standard.stringArray(forKey: Updater.restoreKey) ?? []
        UserDefaults.standard.removeObject(forKey: Updater.restoreKey)
        for p in restore where FileManager.default.fileExists(atPath: p) { openedByFile = true; wm.open(URL(fileURLWithPath: p)) }
        if let shot = ProcessInfo.processInfo.environment["MVIEW_WINDOW_SHOT"] {   // essai : capture de la fenêtre d'une image, puis quitter
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                if let w = WindowManager.shared.controllers.last?.window, let v = w.contentView?.superview, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) { w.displayIfNeeded(); v.cacheDisplay(in: v.bounds, to: rep); try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: shot)) }
                exit(0)
            }
        }
        if let shot = ProcessInfo.processInfo.environment["MVIEW_ABOUT_SHOT"] {   // essai : capture de « À propos », puis quitter
            About.show()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if let v = About.window?.contentView?.superview, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) { v.cacheDisplay(in: v.bounds, to: rep); try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: shot)) }
                exit(0)
            }
        }
        if let shot = ProcessInfo.processInfo.environment["MVIEW_SETTINGS_SHOT"] {   // essai : capture de la fenêtre de réglages, puis quitter
            SettingsWindow.show()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                for i in 0..<3 {
                    if let w = NSApp.windows.first(where: { $0.title == L.t("set.title") }), let v = w.contentView?.superview {
                        SettingsWindow.pickTab?(i); w.displayIfNeeded()
                        if let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) { v.cacheDisplay(in: v.bounds, to: rep); try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(shot)-\(i).png")) }
                    }
                }
                exit(0)
            }
        }
        Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { _ in MainActor.assumeIsolated { Updater.shared.tick() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { Updater.shared.tick() }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { Prefs.quitOnClose }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows: Bool) -> Bool { if !hasVisibleWindows { wm.newWindow() }; return true }
    func application(_ a: NSApplication, open urls: [URL]) {
        openedByFile = true
        for (i, u) in urls.enumerated() { wm.open(u, inNewWindow: Prefs.multi || i == 0) }
    }

    // MARK: actions
    @objc func openPanel() {
        let p = NSOpenPanel(); p.allowsMultipleSelection = true; p.canChooseDirectories = true; p.canChooseFiles = true
        guard p.runModal() == .OK else { return }
        for (i, u) in p.urls.enumerated() { wm.open(u, inNewWindow: Prefs.multi || i == 0) }
    }
    @objc func newWin() { wm.newWindow() }
    @objc func closeWin() { NSApp.keyWindow?.performClose(nil) }
    @objc func reveal() { wm.current?.reveal() }
    @objc func printIt() { wm.current?.printImage() }
    @objc func zoomIn() { wm.current?.canvas.zoom(1.25) }
    @objc func zoomOut() { wm.current?.canvas.zoom(0.8) }
    @objc func fit() { wm.current?.canvas.fitWindow() }
    @objc func actual() { wm.current?.canvas.actualSize() }
    @objc func rotL() { wm.current?.canvas.rotate(-1) }
    @objc func rotR() { wm.current?.canvas.rotate(1) }
    @objc func info() { wm.current?.showInfo(nil) }
    @objc func thumbs() { Prefs.thumbs.toggle() }
    @objc func play() { wm.current?.canvas.togglePlay() }
    @objc func dup() { wm.duplicate() }
    @objc func side() { wm.arrange(sideBySide: true) }
    @objc func tile() { wm.arrange(sideBySide: false) }
    @objc func link() { wm.toggleLink() }
    @objc func about() { About.show() }
    @objc func settings() { SettingsWindow.show() }
    func validateMenuItem(_ m: NSMenuItem) -> Bool {
        if m.action == #selector(thumbs) { m.state = Prefs.thumbs ? .on : .off; return true }
        if m.action == #selector(link) { m.state = wm.linked ? .on : .off; return wm.controllers.count > 1 }
        if m.action == #selector(side) || m.action == #selector(tile) { return wm.controllers.count > 1 }
        if [#selector(zoomIn), #selector(zoomOut), #selector(fit), #selector(actual), #selector(rotL), #selector(rotR), #selector(info), #selector(printIt), #selector(play), #selector(reveal), #selector(dup)].contains(where: { $0 == m.action }) { return wm.current?.canvas.img != nil }
        return true
    }

    // MARK: menus
    private func item(_ title: String, _ sel: Selector?, _ key: String = "", _ mods: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: sel, keyEquivalent: key); i.keyEquivalentModifierMask = mods; i.target = sel == nil ? nil : self; return i
    }
    private func sub(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let m = NSMenu(title: title); items.forEach { m.addItem($0) }
        let i = NSMenuItem(title: title, action: nil, keyEquivalent: ""); i.submenu = m; return i
    }
    private func buildMenus() {
        let sep = { NSMenuItem.separator() }
        let hide = NSMenuItem(title: L.t("menu.hide"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let quit = NSMenuItem(title: L.t("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let ctrl: NSEvent.ModifierFlags = [.control, .command]
        let main = NSMenu()
        main.addItem(sub("mVIEW", [item(L.t("menu.about"), #selector(about)), sep(), item(L.t("menu.settings"), #selector(settings), ","), sep(), hide, sep(), quit]))
        main.addItem(sub(L.t("menu.file"), [item(L.t("menu.new"), #selector(newWin), "n"), item(L.t("menu.open"), #selector(openPanel), "o"), sep(),
                                            item(L.t("menu.reveal"), #selector(reveal), "r"), item(L.t("menu.print"), #selector(printIt), "p"), sep(), item(L.t("menu.close"), #selector(closeWin), "w")]))
        main.addItem(sub(L.t("menu.view"), [item(L.t("menu.zoomIn"), #selector(zoomIn), "+"), item(L.t("menu.zoomOut"), #selector(zoomOut), "-"), item(L.t("menu.fit"), #selector(fit), "0"), item(L.t("menu.actual"), #selector(actual), "1"), sep(),
                                            item(L.t("menu.rotL"), #selector(rotL), "["), item(L.t("menu.rotR"), #selector(rotR), "]"), sep(), item(L.t("menu.info"), #selector(info), "i"), item(L.t("menu.play"), #selector(play), "k"), item(L.t("menu.thumbs"), #selector(thumbs), "t", [.command, .option])]))
        let win = sub(L.t("menu.window"), [item(L.t("win.min"), #selector(NSWindow.performMiniaturize(_:)), "m"), sep(), item(L.t("win.dup"), #selector(dup), "d"), item(L.t("win.side"), #selector(side), "s", ctrl),
                                           item(L.t("win.tile"), #selector(tile), "t", ctrl), item(L.t("win.link"), #selector(link), "l", ctrl), sep()])
        main.addItem(win)
        win.submenu?.items.first?.target = nil
        NSApp.mainMenu = main; NSApp.windowsMenu = win.submenu
    }
}
