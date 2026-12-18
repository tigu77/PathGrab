import Cocoa

let app = NSApplication.shared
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
    precondition(b.image != nil && b.toolTip?.contains("전체") == true)
    b.performClick(nil)
    precondition(board.string(forType: .string) == url.path && b.toolTip == "복사됨")
    print("Example", index+1, "OK", size)
}
RunLoop.current.run(until: Date().addingTimeInterval(1.2))
precondition(view.copyButton.toolTip?.contains("전체") == true)
print("Feedback reset OK")
