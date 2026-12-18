import Foundation

enum Path {
    enum Destination { case folder, reveal }

    static func destination(_ url: URL) -> Destination? {
        var directory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &directory) else { return nil }
        if directory.boolValue, (try? url.resourceValues(forKeys: [.isPackageKey]))?.isPackage == false {
            return .folder
        }
        return .reveal
    }

    // Chromium may expose an entire inline code span without a character range.
    static func label(_ text: String, offset: Int?) -> URL? {
        guard text.utf16.count <= 4096 else { return nil }
        if let offset, let url = find(text, at: offset) { return url }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines.union(
            CharacterSet(charactersIn: "\u{200B}\u{FEFF}\u{60}")))
        guard let url = find(trimmed, at: 0),
              trimmed == url.path || trimmed == url.absoluteString ||
              (trimmed as NSString).expandingTildeInPath == url.path else { return nil }
        return url
    }

    // Accessibility offsets are UTF-16. Only consider paths containing the pointer.
    static func find(_ line: String, at offset: Int) -> URL? {
        let text = line as NSString
        guard offset >= 0, offset < text.length, text.length <= 4096 else { return nil }
        let starts = try! NSRegularExpression(pattern: #"(?<![\p{L}\p{N}._~:/\\-])(?:file:///|~/|/)(?!/)"#)
        let ends = try! NSRegularExpression(pattern: #"[\s"'<>\x60,;:!?\)\]\}。]|\.(?=\s|$)|$"#)
        let range = NSRange(location: 0, length: text.length)
        let stops = ends.matches(in: line, range: range).map { $0.range.location }
        var budget = 64
        for match in starts.matches(in: line, range: range) {
            let start = match.range.location
            if start > offset { break }
            for end in stops.reversed() where end > offset && end > start + match.range.length {
                guard budget > 0 else { return nil }
                budget -= 1
                var path = text.substring(with: NSRange(location: start, length: end-start))
                if path.hasPrefix("file:///") {
                    guard let decoded = String(path.dropFirst(7)).removingPercentEncoding else { continue }
                    path = decoded
                } else {
                    path = (path.replacingOccurrences(of: "\\ ", with: " ") as NSString).expandingTildeInPath
                }
                guard !path.hasPrefix("//"), !path.contains("\n"), !path.contains("\r"),
                      FileManager.default.fileExists(atPath: path) else { continue }
                return URL(fileURLWithPath: path)
            }
        }
        return nil
    }
}
