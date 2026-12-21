import Cocoa

precondition(UI.usesKorean(["ko-KR", "en"]))
precondition(!UI.usesKorean(["ja-JP", "ko-KR"]))
precondition(!UI.usesKorean(["en-KR"]))
precondition(!UI.usesKorean([]))
let korean = CommandLine.arguments.contains("--expect-ko")
precondition(UI.activation == (korean ? "활성화 키" : "Activation key"))
precondition(UI.login == (korean ? "로그인 시 자동 실행" : "Start at login"))
precondition(UI.optional.hasPrefix(korean ? "화면 기록" : "Screen Recording"))
let app = NSApplication.shared
func checkShortcuts() {
    let suite = "PathGrab.Tests." + UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    defer { prefs.removePersistentDomain(forName: suite) }
    for (i, flag) in [Shortcut.Flags.option, .command, .shift].enumerated() {
        prefs.set(i, forKey: "activation")
        precondition(Shortcut.load(prefs) == Shortcut(flag))
    }
    let two = Shortcut([.control,.option])
    precondition(!Shortcut([]).valid && two.valid)
    precondition(two.matches([.control,.option,.capsLock]) { _ in false })
    precondition(!two.matches([.option]) { _ in true })
    precondition(!two.matches([.control,.option,.command]) { _ in true })
    let extra = Shortcut([.command,.shift,.option], 17)
    precondition(!extra.matches(extra.flags) { _ in false })
    precondition(extra.matches(extra.flags) { $0 == 17 })
    prefs.set(try! JSONEncoder().encode(extra), forKey: "shortcut")
    precondition(Shortcut.load(prefs) == extra)
    let binding = ShortcutBinding()
    precondition(binding.bind(two))
    precondition(!binding.bind(Shortcut([])) && binding.current == two)
    if CommandLine.arguments.contains("--check-editor") {
        let timer = Timer(timeInterval: 0.3, repeats: false) { _ in
            guard let window = NSApp.modalWindow else { fatalError("No editor") }
            func views(_ v: NSView) -> [NSView] { [v] + v.subviews.flatMap(views) }
            let all = views(window.contentView!)
            let boxes = all.compactMap { $0 as? NSButton }
            let shift = boxes.first { $0.title == "⇧ Shift" }!
            precondition(shift.bounds.height > 0 && shift.visibleRect.height > 0)
            shift.performClick(nil)
            let list = all.compactMap { $0 as? NSPopUpButton }.first!
            precondition(list.visibleRect.height > 0)
            list.selectItem(withTitle: "F16")
            boxes.first { $0.title == UI.save }!.performClick(nil)
        }
        RunLoop.main.add(timer, forMode: .modalPanel)
        binding.edit(defaults: prefs)
        precondition(binding.current == Shortcut([.control,.option,.shift],106))
        precondition(binding.current == Shortcut.load(prefs))
        print("Editor and registration OK")
    }
}
checkShortcuts()
let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 260, height: 60),
                    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
let view = GrabView()
panel.contentView = view
let board = NSPasteboard.withUniqueName()
defer { board.releaseGlobally() }
view.pasteboard = board
let home = FileManager.default.homeDirectoryForCurrentUser
let examples = ["Documents/Projects/Quarterly-report.pdf",
                "Documents/Projects/2026/Archive/회의 자료/Final presentation/Assets/보고서 최종.pdf",
                "Downloads/테스트 폴더"]
for (index, path) in examples.enumerated() {
    let url = home.appendingPathComponent(path, isDirectory: index == 2)
    let size = view.configure(url, moving: false)
    panel.setContentSize(size)
    view.layoutSubtreeIfNeeded()
    precondition(view.frame.size == size && size.width <= 420)
    if index == 1 { precondition(size.width == 420) }
    precondition(view.folder.stringValue == "~/" + (path as NSString).deletingLastPathComponent)
    precondition(view.label.stringValue == url.lastPathComponent)
    let b = view.copyButton
    let center = NSPoint(x: b.frame.midX, y: b.frame.midY)
    precondition(view.bounds.contains(b.frame) && view.hitTest(center) === b)
    precondition(view.hitTest(NSPoint(x: 29, y: 40)) === view)
    precondition(view.hitTest(NSPoint(x: 90, y: 18)) === view)
    precondition(b.image != nil && b.toolTip == (korean ? "파일명 포함 전체 경로 복사" : "Copy full path including filename"))
    b.performClick(nil)
    precondition(board.string(forType: .string) == url.path && b.toolTip == (korean ? "복사됨" : "Copied"))
    print("Example", index+1, "OK", size)
}
RunLoop.current.run(until: Date().addingTimeInterval(1.2))
precondition(view.copyButton.toolTip == (korean ? "파일명 포함 전체 경로 복사" : "Copy full path including filename"))
print("Feedback reset OK")
