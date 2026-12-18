import Foundation
let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: root) }
let file = root.appendingPathComponent("보고서 1.txt")
try Data().write(to: file)
func check(_ line: String, _ expected: URL?, _ key: String = "보고서") {
    let got = Path.find(line, at: (line as NSString).range(of: key).location)
    precondition(got?.path == expected?.path, "failed: \(line) -> \(String(describing: got))")
}
check("📄 '\(file.path)' here", file)
check(file.path.replacingOccurrences(of: " ", with: "\\ "), file)
check(file.absoluteString, file, "txt")
check("folder: \(root.path)", root, root.lastPathComponent)
check("https://example.com\(file.path)", nil)
check("\(file.path).missing", nil)
check("outside \(file.path)", nil, "outside")
check("see \(file.path):123:4", file)
check(root.appendingPathComponent("missing/subfolder").path, nil, root.lastPathComponent)
precondition(Path.destination(root) == .folder)
precondition(Path.destination(file) == .reveal)
try FileManager.default.removeItem(at: file)
precondition(Path.destination(file) == nil)
print("12 checks passed")
