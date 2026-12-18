import Cocoa

final class CopyButton: NSButton {
    var trackingClick = false
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        trackingClick = true
        defer { trackingClick = false }
        super.mouseDown(with: event)
    }
}

final class GrabView: NSView, NSDraggingSource {
    var file: URL?
    let label = NSTextField(labelWithString: "")
    let folder = NSTextField(labelWithString: "")
    let icon = NSImageView()
    let copyButton = CopyButton()
    var pasteboard: NSPasteboard = .general
    private var feedback: Timer?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 12
        layer?.backgroundColor = NSColor(srgbRed: 0.08, green: 0.14, blue: 0.2, alpha: 1).cgColor
        icon.frame = NSRect(x: 11, y: 12, width: 36, height: 36)
        icon.imageScaling = .scaleProportionallyUpOrDown
        label.font = .systemFont(ofSize: 14, weight: .semibold)
        label.textColor = .white
        folder.font = .systemFont(ofSize: 12)
        folder.textColor = NSColor(white: 0.8, alpha: 1)
        for field in [label, folder] {
            field.usesSingleLineMode = true
            field.lineBreakMode = .byTruncatingMiddle
        }
        copyButton.isBordered = false
        copyButton.imagePosition = .imageOnly
        copyButton.wantsLayer = true
        copyButton.layer?.cornerRadius = 6
        copyButton.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.11).cgColor
        copyButton.target = self
        copyButton.action = #selector(copyPath)
        copyButton.setAccessibilityLabel("파일명 포함 전체 경로 복사")
        addSubview(icon)
        addSubview(label)
        addSubview(folder)
        addSubview(copyButton)
    }
    required init?(coder: NSCoder) { fatalError() }

    func configure(_ url: URL, moving: Bool) -> NSSize {
        file = url
        feedback?.invalidate()
        showCopyState(false)
        label.stringValue = (moving ? "이동  ·  " : "") + url.lastPathComponent
        let parent = url.deletingLastPathComponent().path
        folder.stringValue = (parent as NSString).abbreviatingWithTildeInPath
        folder.toolTip = parent
        label.toolTip = url.lastPathComponent
        icon.image = NSWorkspace.shared.icon(forFile: url.path)
        let width = min(420, max(260, ceil(max(label.intrinsicContentSize.width + 72,
                                                folder.intrinsicContentSize.width + 104))))
        label.frame = NSRect(x: 56, y: 31, width: width-68, height: 20)
        folder.frame = NSRect(x: 56, y: 10, width: width-101, height: 17)
        copyButton.frame = NSRect(x: width-37, y: 5, width: 29, height: 26)
        return NSSize(width: width, height: 60)
    }

    private func showCopyState(_ done: Bool) {
        let title = done ? "복사됨" : "파일명 포함 전체 경로 복사"
        copyButton.toolTip = title
        copyButton.image = NSImage(systemSymbolName: done ? "checkmark" : "doc.on.doc",
                                   accessibilityDescription: title)
        copyButton.contentTintColor = done ? .systemMint : .white
    }

    @objc func copyPath() {
        guard let file else { return }
        pasteboard.clearContents()
        guard pasteboard.setString(file.path, forType: .string) else { return }
        feedback?.invalidate()
        showCopyState(true)
        feedback = Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { [weak self] _ in
            self?.showCopyState(false)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let hit = super.hitTest(point) else { return nil }
        return hit === copyButton || hit.isDescendant(of: copyButton) ? copyButton : self
    }
    var origin: NSPoint?
    var dragging = false
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { origin = event.locationInWindow }
    override func mouseUp(with event: NSEvent) {
        defer { origin = nil }
        guard let origin, !dragging, let file,
              hypot(event.locationInWindow.x-origin.x, event.locationInWindow.y-origin.y) < 3 else { return }
        window?.orderOut(nil)
        guard let destination = Path.destination(file) else { return }
        switch Setting.click.selected {
        case 1:
            NSWorkspace.shared.open(file)
            return
        case 2:
            copyPath()
            return
        default: break
        }
        switch destination {
        case .folder:
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: file.path)
        case .reveal:
            NSWorkspace.shared.activateFileViewerSelecting([file])
        }
    }
    override func mouseDragged(with event: NSEvent) {
        guard let file, let origin, !dragging,
              hypot(event.locationInWindow.x-origin.x, event.locationInWindow.y-origin.y) >= 3 else { return }
        guard FileManager.default.fileExists(atPath: file.path) else { self.origin = nil; window?.orderOut(nil); return }
        dragging = true
        self.origin = nil
        let item = NSDraggingItem(pasteboardWriter: file as NSURL)
        let icon = NSWorkspace.shared.icon(forFile: file.path)
        let pt = event.locationInWindow
        item.setDraggingFrame(NSRect(x: pt.x-16, y: pt.y-16, width: 32, height: 32), contents: icon)
        beginDraggingSession(with: [item], event: event, source: self)
    }
    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        Setting.operation
    }
    // Option is also the system copy modifier. Honor the menu choice consistently.
    func ignoreModifierKeys(for session: NSDraggingSession) -> Bool {
        true
    }
    func draggingSession(_ session: NSDraggingSession, endedAt point: NSPoint, operation: NSDragOperation) {
        dragging = false
        window?.orderOut(nil)
    }
}
