import Cocoa
import CryptoKit

enum Update {
    private static let publicKey = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAElSIlZGsP3oi9lxfZhWZ+keG0NmVQZsnfMd54/yV+hzAewxLgFwIg0CdlW4lejrdI4SSJIFqF4fGxy0M9Ovg3fA=="
    static let latest = "https://api.github.com/repos/tigu77/PathGrab/releases/latest"
    static let releases = "https://github.com/tigu77/PathGrab/releases/download/"
    enum Failure: Error { case invalid, network, installation }
    struct Release: Decodable {
        let tag_name: String
        let draft, prerelease: Bool
    }
    static func newer(_ data: Data, current: String) throws -> String? {
        let release = try JSONDecoder().decode(Release.self, from: data)
        let version = String(release.tag_name.dropFirst())
        func components(_ value: String) throws -> [Int32] {
            let numbers = value.split(separator: ".").compactMap { Int32($0) }
            guard numbers.count == 3, numbers.allSatisfy({ $0 >= 0 }),
                  numbers.map(String.init).joined(separator: ".") == value else { throw Failure.invalid }
            return numbers
        }
        guard !release.draft, !release.prerelease, release.tag_name.hasPrefix("v") else { throw Failure.invalid }
        return try components(current).lexicographicallyPrecedes(components(version)) ? version : nil
    }
    static func installer(_ version: String) -> String { "PathGrab-\(version)-macOS-universal.pkg" }
    static func expected(_ sums: Data, _ signature: Data, name: String) throws -> String {
        let key = try P256.Signing.PublicKey(derRepresentation: Data(base64Encoded: publicKey)!)
        let sig = try P256.Signing.ECDSASignature(derRepresentation: signature)
        guard key.isValidSignature(sig, for: sums) else { throw Failure.invalid }
        let rows = String(decoding: sums, as: UTF8.self).split(separator: "\n")
            .filter { $0.count == 66 + name.count && $0.hasSuffix("  " + name) }
        guard rows.count == 1 else { throw Failure.invalid }
        return String(rows[0].prefix(64))
    }
    static func verify(_ file: URL, hash: String) throws {
        let data = try Data(contentsOf: file, options: .mappedIfSafe)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == hash else { throw Failure.invalid }
    }
    static func download(_ url: String, session: URLSession, limit: Int) async throws -> URL {
        guard let remote = URL(string: url) else { throw Failure.invalid }
        let (file, response) = try await session.download(from: remote)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              http.url?.scheme == "https",
              let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size > 0 && size <= limit else {
            try? FileManager.default.removeItem(at: file)
            throw Failure.network
        }
        return file
    }
    static func metadata(_ url: String, session: URLSession) async throws -> Data {
        let file = try await download(url, session: session, limit: 1024 * 1024)
        defer { try? FileManager.default.removeItem(at: file) }
        return try Data(contentsOf: file)
    }
    static func install(_ package: URL) throws {
        let installer = Process()
        installer.executableURL = URL(fileURLWithPath: "/usr/sbin/installer")
        installer.arguments = ["-pkg", package.path, "-target", "CurrentUserHomeDirectory"]
        do { try installer.run() } catch { throw Failure.installation }
        installer.waitUntilExit()
        guard installer.terminationStatus == 0 else { throw Failure.installation }
    }
    static func reopenAfterExit(of pid: Int32) throws {
        let app = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/PathGrab.app")
        // Wait for this process to release the global shortcut before reopening.
        let restart = Process()
        restart.executableURL = URL(fileURLWithPath: "/bin/sh")
        restart.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; exec /usr/bin/open \"$2\"",
                             "PathGrab", String(pid), app.path]
        do { try restart.run() } catch { throw Update.Failure.installation }
    }
}

@MainActor
final class UpdateMenu: NSObject, NSMenuItemValidation {
    private static let title = UI.text("Check for Updates…", "업데이트 확인…")
    private var busy = false
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool { !busy }
    func add(to menu: NSMenu) {
        menu.addItem(.separator())
        menu.addItem(withTitle: Self.title, action: #selector(check(_:)), keyEquivalent: "").target = self
    }
    private func alert(_ message: String, detail: String = "", confirm: Bool = false) -> Bool {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = detail
        alert.addButton(withTitle: confirm ? UI.text("Install Update", "업데이트 설치") : UI.ok)
        if confirm { alert.addButton(withTitle: UI.cancel) }
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal() == .alertFirstButtonReturn
    }
    @objc private func check(_ item: NSMenuItem) {
        guard !busy else { return }
        busy = true
        item.title = UI.text("Checking…", "업데이트 확인 중…")
        Task {
            defer { busy = false; item.title = Self.title }
            do { try await run(item) }
            catch {
                let message: String
                switch error {
                case is URLError, Update.Failure.network:
                    message = UI.text("Could not download the GitHub release. Try again later.", "GitHub 릴리스를 받지 못했습니다. 잠시 후 다시 시도하세요.")
                case Update.Failure.installation:
                    message = UI.text("Installation failed. Check the app in ~/Applications.", "설치하지 못했습니다. ~/Applications에서 앱을 확인하세요.")
                default:
                    message = UI.text("Update verification failed. Nothing was installed.", "업데이트를 검증할 수 없어 설치하지 않았습니다.")
                }
                _ = alert("PathGrab", detail: message)
            }
        }
    }

    private func run(_ item: NSMenuItem) async throws {
        let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as! String
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 180
        config.httpAdditionalHeaders = ["User-Agent": "PathGrab/" + current]
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        let release = try await Update.metadata(Update.latest, session: session)
        guard let version = try Update.newer(release, current: current) else {
            _ = alert(UI.text("PathGrab \(current) is up to date.", "최신 버전을 사용 중입니다. (PathGrab \(current))"))
            return
        }
        let base = Update.releases + "v" + version + "/"
        let name = Update.installer(version)
        let sums = try await Update.metadata(base + "SHA256SUMS.txt", session: session)
        let signature = try await Update.metadata(base + "SHA256SUMS.txt.sig", session: session)
        let hash = try Update.expected(sums, signature, name: name)
        guard alert("PathGrab \(current) → \(version)", detail: UI.text(
            "Install in ~/Applications and restart PathGrab?",
            "~/Applications에 설치하고 PathGrab을 다시 시작하시겠습니까?"), confirm: true) else { return }

        item.title = UI.text("Installing update…", "업데이트 설치 중…")
        let panel = NSPanel(contentRect: NSRect(x: 0,y: 0,width: 300,height: 60),
                            styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = "PathGrab · " + item.title
        let bar = NSProgressIndicator(frame: NSRect(x: 20,y: 20,width: 260,height: 20))
        panel.contentView?.addSubview(bar)
        panel.center()
        panel.orderFront(nil)
        bar.startAnimation(nil)
        defer { panel.orderOut(nil) }
        let temp = try await Update.download(base + name, session: session, limit: 64 * 1024 * 1024)
        let package = temp.appendingPathExtension("pkg")
        try await Task.detached {
            defer {
                try? FileManager.default.removeItem(at: temp)
                try? FileManager.default.removeItem(at: package)
            }
            try FileManager.default.moveItem(at: temp, to: package)
            try Update.verify(package, hash: hash)
            try Update.install(package)
        }.value
        try Update.reopenAfterExit(of: ProcessInfo.processInfo.processIdentifier)
        NSApp.terminate(nil)
    }
}
