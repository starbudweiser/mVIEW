// mVIEW — mise à jour depuis les releases GitHub : recherche quotidienne, vérification de la signature, remplacement et relance.
import AppKit

enum VersionCompare {
    static func parts(_ v: String) -> [Int] { v.trimmingCharacters(in: CharacterSet(charactersIn: "vV ")).split(separator: ".").map { Int($0.filter(\.isNumber)) ?? 0 } }
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = parts(a), y = parts(b)
        for i in 0..<max(x.count, y.count) { let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0; if p != q { return p > q } }
        return false
    }
}

@MainActor
final class Updater {
    static let shared = Updater()
    static var isDevBuild: Bool { Bundle.main.bundleIdentifier?.hasSuffix(".dev") ?? false }
    static let restoreKey = "restoreAfterUpdate"
    /// Un traitement ou un dialogue en cours (impression, ouverture de fichier…) : on attend.
    private var busy: Bool { NSApp.modalWindow != nil || NSApp.windows.contains { $0.attachedSheet != nil } || NSPrintOperation.current != nil }
    enum State: Equatable { case idle, checking, upToDate, available(String), downloading, failed(String) }
    static let repo = "starbudweiser/mVIEW"
    static let teamID = "35KLMK53PN"
    static let changed = Notification.Name("mview.updater.changed")

    private(set) var state: State = .idle { didSet { NotificationCenter.default.post(name: Self.changed, object: nil) } }
    private var assetURL: URL?
    private var checking = false
    var currentVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0" }
    var autoUpdate: Bool { get { UserDefaults.standard.object(forKey: "autoUpdate") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "autoUpdate") } }

    /// Appelé toutes les heures : une recherche par jour ; installation automatique sans toucher à une fenêtre en cours d'usage.
    func tick() {
        guard !Self.isDevBuild, autoUpdate else { return }
        let last = UserDefaults.standard.object(forKey: "updateLastCheck") as? Date ?? .distantPast
        switch state {
        case .available: Task { await install() }
        case .checking, .downloading: break
        default:
            if Date().timeIntervalSince(last) > 24 * 3600 { Task { await check(); await install() } }
        }
    }

    func check() async {
        guard !Self.isDevBuild, !checking, state != .downloading else { return }
        checking = true; state = .checking; defer { checking = false }
        do {
            var req = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept"); req.timeoutInterval = 20
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200, let json = try JSONSerialization.jsonObject(with: data) as? [String: Any], let tag = json["tag_name"] as? String else { throw UpdateError.noRelease }
            UserDefaults.standard.set(Date(), forKey: "updateLastCheck")
            let zip = (json["assets"] as? [[String: Any]] ?? []).first { ($0["name"] as? String)?.hasSuffix(".zip") == true }
            guard VersionCompare.isNewer(tag, than: currentVersion) else { state = .upToDate; return }
            guard let s = zip?["browser_download_url"] as? String, let url = URL(string: s) else { throw UpdateError.noRelease }
            assetURL = url; state = .available(tag.trimmingCharacters(in: CharacterSet(charactersIn: "vV")))
        } catch { state = .failed(error.localizedDescription) }
    }

    func install() async {
        guard case .available(let ver) = state, let url = assetURL, !busy else { return }
        state = .downloading
        do {
            let work = FileManager.default.temporaryDirectory.appendingPathComponent("mVIEW-update-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
            let (tmp, resp) = try await URLSession.shared.download(from: url)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw UpdateError.download }
            let zip = work.appendingPathComponent("update.zip"); try FileManager.default.moveItem(at: tmp, to: zip)
            let out = work.appendingPathComponent("out")
            try await Self.run("/usr/bin/ditto", ["-x", "-k", zip.path, out.path])
            let app = out.appendingPathComponent("mVIEW.app")
            try await Self.verify(app)
            guard !busy else { state = .available(ver); return }
            // Les images ouvertes sont rouvertes par la nouvelle version.
            UserDefaults.standard.set(WindowManager.shared.controllers.compactMap { $0.url?.path }, forKey: Self.restoreKey)
            try Self.swapAndRelaunch(new: app, work: work)
        } catch { state = .failed(error.localizedDescription) }
    }

    enum UpdateError: LocalizedError {
        case noRelease, download, badSignature, badVersion
        var errorDescription: String? { switch self { case .noRelease: return L.t("upd.err.none"); case .download: return L.t("upd.err.download"); case .badSignature: return L.t("upd.err.signature"); case .badVersion: return L.t("upd.err.version") } }
    }
    private static func verify(_ app: URL) async throws {
        try await run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        let info = try await run("/usr/bin/codesign", ["-dv", "--verbose=2", app.path])
        guard info.contains("TeamIdentifier=\(teamID)") else { throw UpdateError.badSignature }
        guard let plist = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist")), plist["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
              let v = plist["CFBundleShortVersionString"] as? String, VersionCompare.isNewer(v, than: Updater.shared.currentVersion) else { throw UpdateError.badVersion }
    }
    private static func swapAndRelaunch(new: URL, work: URL) throws {
        let target = Bundle.main.bundlePath, script = work.appendingPathComponent("swap.sh")
        let body = "#!/bin/sh\nwhile kill -0 \(ProcessInfo.processInfo.processIdentifier) 2>/dev/null; do sleep 0.3; done\n/usr/bin/ditto \"\(new.path)\" \"\(target).new\" && rm -rf \"\(target)\" && mv \"\(target).new\" \"\(target)\"\n/usr/bin/open -g \"\(target)\"\nrm -rf \"\(work.path)\"\n"
        try body.write(to: script, atomically: true, encoding: .utf8)
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = [script.path]
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try p.run(); NSApp.terminate(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { exit(0) }
    }
    @discardableResult
    private static func run(_ exe: String, _ args: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { cont in
            DispatchQueue.global().async {
                let p = Process(), pipe = Pipe(); p.executableURL = URL(fileURLWithPath: exe); p.arguments = args; p.standardOutput = pipe; p.standardError = pipe
                do { try p.run() } catch { cont.resume(throwing: error); return }
                let data = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
                if p.terminationStatus == 0 { cont.resume(returning: String(decoding: data, as: UTF8.self)) }
                else { cont.resume(throwing: exe.hasSuffix("codesign") ? UpdateError.badSignature : UpdateError.download) }
            }
        }
    }
}
