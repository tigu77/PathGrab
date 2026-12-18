import CoreGraphics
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

    // Read the directory argument as text only. A suffix can contain many more paths.
    static func changeDirectory(_ text: String) -> (url: URL, span: NSRange)? {
        guard text.utf16.count <= 4096, !text.contains("\n"),
              let match = cd.firstMatch(in: text, range: NSRange(location: 0, length: text.utf16.count))
        else { return nil }
        let span = match.range(at: 1)
        let raw = (text as NSString).substring(with: span)
        let literal = raw.replacingOccurrences(of: "\\ ", with: " ")
        guard literal.hasPrefix("/") || literal.hasPrefix("~/"), !literal.hasPrefix("//"),
              !literal.contains("$"), !literal.contains("\u{60}") else { return nil }
        let path = (literal as NSString).expandingTildeInPath
        let url = URL(fileURLWithPath: path)
        guard destination(url) == .folder else { return nil }
        return (url, span)
    }

    private static let cd = try! NSRegularExpression(
        pattern: #"^\s*(?:command\s*=\s*|\$\s+)?cd\s+(?:--\s+)?["']?((?:~/|/)[^"';&|\r\n]*?)(?:["']|\s*(?:&&|\|\||;|\||$))"#)

    static func commandHit(_ text: String, point: CGPoint, frame: CGRect?,
                           bounds: (NSRange) -> CGRect?) -> URL? {
        guard let target = changeDirectory(text) else { return nil }
        if let box = bounds(target.span), !box.isEmpty, box != frame {
            return box.contains(point) ? target.url : nil
        }
        // Single-line monospace labels can be clipped by CSS. Do not scale the
        // full hidden command down to the width of its visible container.
        guard let frame, frame.contains(point), frame.height > 0 else { return nil }
        let advance = frame.width / CGFloat(text.utf16.count)
        let cell = advance < frame.height * 0.32 || advance > frame.height * 0.65
            ? frame.height * 0.44 : advance
        let position = (point.x - frame.minX) / cell
        return position >= CGFloat(target.span.location) && position < CGFloat(NSMaxRange(target.span))
            ? target.url : nil
    }

    static func terminalDirectory(_ document: String?) -> URL? {
        guard let document, let url = URL(string: document), url.isFileURL,
              url.path.hasPrefix("/"), !url.path.hasPrefix("//"),
              url.user == nil, url.port == nil, url.query == nil, url.fragment == nil else { return nil }
        let host = (url.host ?? "").lowercased()
        guard host.isEmpty || host == "localhost" || host == ProcessInfo.processInfo.hostName.lowercased()
        else { return nil }
        var directory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &directory),
              directory.boolValue else { return nil }
        return URL(fileURLWithPath: url.path, isDirectory: true)
    }

    // A clipped buffer edge is not proof of a path boundary.
    static func logicalLine(_ buffer: String, at offset: Int, clippedStart: Bool = false,
                            clippedEnd: Bool = false) -> (String, Int)? {
        let ns = buffer as NSString
        guard offset >= 0, offset < ns.length else { return nil }
        var start = 0, end = 0
        ns.getLineStart(&start, end: nil, contentsEnd: &end, for: NSRange(location: offset,length: 1))
        guard offset < end, !(clippedStart && start == 0),
              !(clippedEnd && end == ns.length) else { return nil }
        let line = ns.substring(with: NSRange(location: start,length: end-start))
        return (line, offset-start)
    }

    private static let relativeStarts = try! NSRegularExpression(
        pattern: #"(?<![^\s"'(\[={\x60])(?:\.\.?/|[\p{L}\p{N}._+@-]+/)(?!/)"#)

    // Accessibility offsets are UTF-16. Only consider paths containing the pointer.
    static func find(_ line: String, at offset: Int, relativeTo directory: URL? = nil) -> URL? {
        let text = line as NSString
        guard offset >= 0, offset < text.length, text.length <= 4096 else { return nil }
        let starts = try! NSRegularExpression(pattern: #"(?<![\p{L}\p{N}._~:/\\-])(?:file:///|~/|/)(?!/)"#)
        let ends = try! NSRegularExpression(pattern: #"[\s"'<>\x60,;:!?\)\]\}。]|\.(?=\s|$)|$"#)
        let range = NSRange(location: 0, length: text.length)
        let stops = ends.matches(in: line, range: range).map { $0.range.location }
        var budget = 64
        var candidates = starts.matches(in: line, range: range)
        if directory != nil {
            candidates += relativeStarts.matches(in: line, range: range)
            candidates.sort { $0.range.location > $1.range.location }
        }
        for match in candidates {
            let start = match.range.location
            if start > offset { continue }
            for end in stops.reversed() where end > offset && end >= start + match.range.length {
                guard budget > 0 else { return nil }
                budget -= 1
                var path = text.substring(with: NSRange(location: start, length: end-start))
                if path == "/" || path == "file:///" { continue }
                if path.hasPrefix("file:///") {
                    guard let decoded = String(path.dropFirst(7)).removingPercentEncoding else { continue }
                    path = decoded
                } else {
                    path = (path.replacingOccurrences(of: "\\ ", with: " ") as NSString).expandingTildeInPath
                }
                if !path.hasPrefix("/") {
                    guard let directory else { continue }
                    path = directory.appendingPathComponent(path).standardizedFileURL.path
                }
                guard !path.hasPrefix("//"), !path.contains("\n"), !path.contains("\r"),
                      FileManager.default.fileExists(atPath: path) else { continue }
                return URL(fileURLWithPath: path)
            }
        }
        return nil
    }
}
