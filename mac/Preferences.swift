import Cocoa

enum Setting: String, CaseIterable {
    case click, drag

    var title: String {
        switch self {
        case .click: return UI.click
        case .drag: return UI.drag
        }
    }
    var choices: [String] {
        switch self {
        case .click: return [UI.reveal, UI.open, UI.copyPath]
        case .drag: return [UI.copy, UI.move]
        }
    }
    var selected: Int {
        let index = UserDefaults.standard.integer(forKey: rawValue)
        return choices.indices.contains(index) ? index : 0
    }
    var current: String { choices[selected] }
    static var operation: NSDragOperation { drag.selected == 1 ? .move : .copy }
}
