import Cocoa
import Carbon.HIToolbox

struct Shortcut: Equatable, Codable {
    typealias Flags = NSEvent.ModifierFlags
    static let modifiers: [(Flags, String, Int)] = [
        (.control, "⌃ Control", controlKey), (.option, "⌥ Option", optionKey),
        (.shift, "⇧ Shift", shiftKey), (.command, "⌘ Command", cmdKey)
    ]
    static let mask = modifiers.reduce(Flags()) { $0.union($1.0) }
    static let keys: [(String, UInt16)] = {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")
        let codes: [UInt16] = [0,11,8,2,14,3,5,4,34,38,40,37,46,45,31,35,12,15,1,17,32,9,13,7,16,6,
                               29,18,19,20,21,23,22,26,28,25]
        let fn: [UInt16] = [122,120,99,118,96,97,98,100,101,109,103,111,105,107,113,106,64,79,80,90]
        return [("Space",49)] + zip(letters,codes).map { (String($0),$1) }
            + fn.enumerated().map { ("F\($0.offset+1)",$0.element) }
            + [("←",123),("→",124),("↑",126),("↓",125)]
    }()
    private let raw: UInt
    let code: UInt16?
    var flags: Flags { Flags(rawValue: raw) }
    init(_ flags: Flags, _ code: UInt16? = nil) { raw = flags.rawValue; self.code = code }
    var valid: Bool {
        !flags.isEmpty && flags.isSubset(of: Self.mask) &&
            (code == nil || Self.keys.contains { $0.1 == code })
    }
    var title: String {
        var parts = Self.modifiers.filter { flags.contains($0.0) }.map { $0.1 }
        if let key = Self.keys.first(where: { $0.1 == code }) { parts.append(key.0) }
        return parts.joined(separator: " + ")
    }
    static func load(_ defaults: UserDefaults = .standard) -> Shortcut {
        if let data = defaults.data(forKey: "shortcut"),
           let saved = try? JSONDecoder().decode(Self.self, from: data), saved.valid { return saved }
        let legacy: [Flags] = [.option,.command,.shift]
        let index = defaults.integer(forKey: "activation")
        return Shortcut(legacy.indices.contains(index) ? legacy[index] : .option)
    }
    func matches(_ current: Flags, down: (UInt16) -> Bool) -> Bool {
        current.intersection(Self.mask) == flags && (code.map(down) ?? true)
    }
    var held: Bool {
        matches(NSEvent.modifierFlags) { CGEventSource.keyState(.combinedSessionState, key: $0) }
    }
}

// Reserve only shortcuts with an extra key. Modifier-only gestures stay passive.
final class ShortcutBinding {
    private var token: EventHotKeyRef?
    private(set) var current: Shortcut?
    deinit { if let token { UnregisterEventHotKey(token) } }
    func bind(_ choice: Shortcut) -> Bool {
        guard choice.valid else { return false }
        if current == choice { return true }
        var next: EventHotKeyRef?
        if let code = choice.code {
            let mods = Shortcut.modifiers.filter { choice.flags.contains($0.0) }.reduce(0) { $0 | $1.2 }
            let id = EventHotKeyID(signature: 0x50475242, id: UInt32(code))
            guard RegisterEventHotKey(UInt32(code), UInt32(mods), id, GetApplicationEventTarget(),
                                      0, &next) == noErr else { return false }
        }
        if let token { UnregisterEventHotKey(token) }
        token = next
        current = choice
        return true
    }

    private var resetPreview: (() -> Void)?
    @objc private func restoreDefault() { resetPreview?() }

    func edit(defaults: UserDefaults = .standard) {
        let initial = current ?? Shortcut.load(defaults)
        let alert = NSAlert()
        alert.messageText = UI.activation
        alert.informativeText = UI.shortcutHint
        let save = alert.addButton(withTitle: UI.save)
        alert.addButton(withTitle: UI.cancel)
        let preview = NSTextField(labelWithString: initial.title)
        preview.font = .systemFont(ofSize: 16, weight: .semibold)
        preview.alignment = .center
        preview.maximumNumberOfLines = 2
        preview.lineBreakMode = .byWordWrapping
        let box = NSBox(frame: NSRect(x: 0, y: 0, width: 320, height: 64))
        box.boxType = .custom
        box.cornerRadius = 9
        box.borderColor = .separatorColor
        box.fillColor = .controlBackgroundColor
        box.addSubview(preview)
        preview.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            preview.centerYAnchor.constraint(equalTo: box.centerYAnchor),
            preview.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 6),
            preview.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -6)
        ])
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 100))
        box.setFrameOrigin(NSPoint(x: 0, y: 36))
        container.addSubview(box)
        let reset = NSButton(title: UI.resetShortcut, target: self, action: #selector(restoreDefault))
        reset.bezelStyle = .inline
        reset.sizeToFit()
        reset.setFrameOrigin(NSPoint(x: (container.bounds.width - reset.frame.width)/2, y: 5))
        container.addSubview(reset)
        alert.accessoryView = container
        // Let the editor receive even the currently registered shortcut.
        let previous = current
        if let token {
            UnregisterEventHotKey(token)
            self.token = nil
            current = nil
        }
        defer { if current == nil, let previous { _ = bind(previous) } }
        var selected = initial
        func show(_ choice: Shortcut) {
            selected = choice
            save.isEnabled = choice.valid
            preview.textColor = choice.valid ? .labelColor : .systemRed
            preview.stringValue = choice.valid ? choice.title :
                (choice.flags.isEmpty ? UI.needModifier : UI.unsupported)
            alert.informativeText = UI.shortcutHint
        }
        resetPreview = { show(Shortcut(.option)) }
        defer { resetPreview = nil }
        var last = NSEvent.modifierFlags.intersection(Shortcut.mask)
        NSApp.activate(ignoringOtherApps: true)
        let monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { event in
            guard event.window === alert.window || (event.window == nil && alert.window.isKeyWindow) else { return event }
            let flags = event.modifierFlags.intersection(Shortcut.mask)
            if event.type == .flagsChanged {
                // Releases must not overwrite the full chord with its last modifier.
                let added = flags.subtracting(last)
                last = flags
                guard !added.isEmpty else { return event }
                show(Shortcut(flags))
            } else {
                if event.keyCode == 53 { NSApp.abortModal(); return nil }
                if flags.isEmpty && [36, 76, 48].contains(event.keyCode) { return event }
                guard !event.isARepeat else { return nil }
                show(Shortcut(flags, event.keyCode))
            }
            return nil
        }
        defer { if let monitor { NSEvent.removeMonitor(monitor) } }
        while alert.runModal() == .alertFirstButtonReturn {
            if bind(selected) {
                defaults.set(try? JSONEncoder().encode(selected), forKey: "shortcut")
                return
            }
            alert.informativeText = UI.conflict
            save.isEnabled = false
        }
    }
}
