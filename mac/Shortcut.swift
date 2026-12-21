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

    func edit(defaults: UserDefaults = .standard) {
        let initial = current ?? Shortcut.load(defaults)
        let alert = NSAlert()
        alert.messageText = UI.activation
        alert.informativeText = UI.shortcutHint
        alert.addButton(withTitle: UI.save)
        alert.addButton(withTitle: UI.cancel)
        let boxes = Shortcut.modifiers.map { flag, name, _ in
            let box = NSButton(checkboxWithTitle: name, target: nil, action: nil)
            box.state = initial.flags.contains(flag) ? .on : .off
            return box
        }
        let popup = NSPopUpButton()
        popup.addItems(withTitles: [UI.none] + Shortcut.keys.map { $0.0 })
        popup.selectItem(at: (Shortcut.keys.firstIndex { $0.1 == initial.code } ?? -1) + 1)
        let row = NSStackView(views: [NSTextField(labelWithString: UI.extra), popup])
        let stack = NSStackView(views: boxes + [row])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 9
        stack.frame.size = NSSize(width: 290, height: stack.fittingSize.height)
        alert.accessoryView = stack
        NSApp.activate(ignoringOtherApps: true)
        while alert.runModal() == .alertFirstButtonReturn {
            var flags = Shortcut.Flags()
            for (i,box) in boxes.enumerated() where box.state == .on { flags.insert(Shortcut.modifiers[i].0) }
            let index = popup.indexOfSelectedItem
            let selected = Shortcut(flags, index > 0 ? Shortcut.keys[index-1].1 : nil)
            if bind(selected) {
                defaults.set(try? JSONEncoder().encode(selected), forKey: "shortcut")
                return
            }
            alert.informativeText = flags.isEmpty ? UI.needModifier : UI.conflict
        }
    }
}
