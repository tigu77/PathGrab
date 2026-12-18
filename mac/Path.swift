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

    // Some accessible terminals expose one list item per visible grid row.
    // Resolve the whole run before trying a path: a prefix may itself be a folder.
    static func gridPath(point: CGPoint, canvas: CGRect, count: Int,
                         row: (Int) -> (text: String, width: CGFloat)?) -> URL? {
        guard count > 0, canvas.contains(point) else { return nil }
        let index = Int((point.y - canvas.minY) * CGFloat(count) / canvas.height)
        guard index < count, let current = row(index), current.width > 0,
              point.x - canvas.minX < current.width else { return nil }
        guard current.text.utf16.count <= 4096 else { return nil }
        var offset = Int((point.x - canvas.minX) * CGFloat(current.text.utf16.count) / current.width)
        var line = current.text
        var first = index, last = index, width = current.width
        while first > 0, let previous = row(first - 1), abs(previous.width - canvas.width) <= 1 {
            guard last - first < 12, previous.text.utf16.count + line.utf16.count <= 4096 else { return nil }
            first -= 1
            line = previous.text + line
            offset += previous.text.utf16.count
        }
        while abs(width - canvas.width) <= 1 {
            guard last + 1 < count, last - first < 12 else { return nil }
            last += 1
            guard let next = row(last) else { break }
            guard next.text.utf16.count + line.utf16.count <= 4096 else { return nil }
            line += next.text
            width = next.width
        }
        guard !line.contains("\n"), !line.contains("\r") else { return nil }
        return find(line, at: offset)
    }

    // Used only for a single visible row without character-level coordinates.
    static func atPoint(_ text: String, box: CGRect, point: CGPoint) -> URL? {
        guard box.width > 1, box.height > 1, box.insetBy(dx: -1, dy: -2).contains(point),
              text.utf16.count <= 4096, text.contains("/"),
              !text.contains("\n"), !text.contains("\r") else { return nil }
        let offset = Int((point.x-box.minX) * CGFloat(text.utf16.count) / box.width)
        return find(text, at: min(max(offset,0),text.utf16.count-1))
    }

    // Treat metadata as a single literal path. Never follow remote or web URLs.
    static func localTarget(_ value: String) -> URL? {
        guard value.utf16.count <= 4096, !value.contains("\n"), !value.contains("\r") else { return nil }
        let path: String
        if value.hasPrefix("file:///") {
            guard let url = URL(string: value), url.isFileURL, url.query == nil,
                  url.fragment == nil, (url.host ?? "").isEmpty else { return nil }
            path = url.path
        } else if value.hasPrefix("~/") {
            path = (value as NSString).expandingTildeInPath
        } else {
            path = value
        }
        guard path.hasPrefix("/"), path != "/", !path.hasPrefix("//"), !path.contains("\0"),
              FileManager.default.fileExists(atPath: path) else { return nil }
        return URL(fileURLWithPath: path)
    }

    static func labelOffset(_ index: Int?, frame: CGRect?, point: CGPoint) -> Int? {
        // Some providers report position zero everywhere on a static label.
        guard index == 0, let frame, point.x > frame.minX + frame.height else { return index }
        return nil
    }

    // A provider may expose an entire inline label without a character range.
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

    private static let starts = try! NSRegularExpression(pattern: #"(?<![\p{L}\p{N}._~:/\\-])(?:file:///|~/|/)(?!/)"#)
    private static let ends = try! NSRegularExpression(pattern: #"[\s"'<>\x60,;:!?\)\]\}。]|\.(?=\s|$)|$"#)
    private static let relativeStarts = try! NSRegularExpression(
        pattern: #"(?<![^\s"'(\[={\x60])(?:\.\.?/|[\p{L}\p{N}._+@-]+/)(?!/)"#)

    // Accessibility offsets are UTF-16. Only consider paths containing the pointer.
    static func find(_ line: String, at offset: Int, relativeTo directory: URL? = nil) -> URL? {
        let text = line as NSString
        guard offset >= 0, offset < text.length, text.length <= 4096 else { return nil }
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

// One short-lived lookup per pointer sample. Only explicit local targets may
// supply a result when visible text has no path. Never redirect a missing path.
struct PathLookup {
    let point: CGPoint
    private var sawPath = false
    private var link: String?
    private var help: String?

    init(_ point: CGPoint) { self.point = point }

    mutating func line(_ text: String, at offset: Int, directory: @autoclosure () -> URL?) -> URL? {
        guard text.contains("/") else { return nil }
        sawPath = true
        if let file = Path.find(text, at: offset) { return file }
        guard let base = directory() else { return nil }
        return Path.find(text, at: offset, relativeTo: base)
    }

    mutating func label(_ text: String, offset: Int?, frame: CGRect?,
                        bounds: (NSRange) -> CGRect?) -> URL? {
        guard text.utf16.count <= 4096, text.contains("/") else { return nil }
        sawPath = true
        if let file = Path.label(text, offset: offset) { return file }
        if text.contains("cd "), let file = Path.commandHit(text, point: point, frame: frame, bounds: bounds) {
            return file
        }
        guard offset == nil, let frame, frame.height < 60 else { return nil }
        return Path.atPoint(text, box: frame, point: point)
    }

    var needsMetadata: Bool { !sawPath && link == nil }

    mutating func remember(link: String? = nil, help: String? = nil) {
        if self.link == nil, let link, !link.isEmpty { self.link = link }
        if self.help == nil, let help, !help.isEmpty { self.help = help }
    }

    func fallback() -> URL? {
        guard !sawPath, let target = link ?? help else { return nil }
        return Path.localTarget(target)
    }
}
