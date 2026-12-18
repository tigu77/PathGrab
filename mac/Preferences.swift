import Cocoa

enum Setting: String, CaseIterable {
    case activation, click, drag

    var title: String {
        switch self {
        case .activation: return "활성화 키"
        case .click: return "클릭"
        case .drag: return "드래그"
        }
    }
    var choices: [String] {
        switch self {
        case .activation: return ["⌥ Option", "⌘ Command", "⇧ Shift"]
        case .click: return ["Finder에서 보기", "바로 열기", "경로 복사"]
        case .drag: return ["복사", "이동"]
        }
    }
    var selected: Int {
        let index = UserDefaults.standard.integer(forKey: rawValue)
        return choices.indices.contains(index) ? index : 0
    }
    var current: String { choices[selected] }
    static var held: Bool {
        let flags: [NSEvent.ModifierFlags] = [.option, .command, .shift]
        return NSEvent.modifierFlags.contains(flags[activation.selected])
    }
    static var operation: NSDragOperation { drag.selected == 1 ? .move : .copy }
}
