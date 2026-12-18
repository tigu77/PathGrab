import CoreGraphics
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
try Data().write(to: file)
precondition(Path.label(" \u{200B}\(file.path)\n", offset: nil)?.path == file.path)
precondition(Path.label("PDF: \(file.path)", offset: 6)?.path == file.path)
precondition(Path.label("PDF: \(file.path)", offset: nil) == nil)
precondition(Path.label(file.path, offset: 9999)?.path == file.path)
let cmd = "command=cd \(root.path) && ls -la && which tool"
let frame = CGRect(x: 14, y: 10, width: cmd.utf16.count*7, height: 16)
let middle = CGPoint(x: 230, y: 18)
precondition(Path.commandHit(cmd, point: middle, frame: frame) { _ in nil }?.path == root.path)
precondition(Path.commandHit(cmd, point: .init(x: 18, y: 12), frame: frame) { _ in nil } == nil)
precondition(Path.commandHit(cmd, point: middle, frame: frame) { _ in CGRect(x: 300,y: 10,width: 200,height: 16) } == nil)
precondition(Path.changeDirectory("cd '\(root.path)' && ls")?.url.path == root.path)
precondition(Path.changeDirectory("cd \(file.path)") == nil)
precondition(Path.changeDirectory("cd \(root.path)/missing && ls") == nil)
precondition(Path.commandHit(cmd + String(repeating: " argument",count: 50), point: middle, frame:frame) { _ in nil }?.path == root.path)

let sub = root.appendingPathComponent("sample", isDirectory: true)
try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: false)
let nested = sub.appendingPathComponent("hello.txt")
try Data().write(to: nested)
func terminal(_ line: String, _ marker: String, _ expected: URL?, base: URL? = root) {
    let buffer = "unrelated line\n" + line + "\nother output"
    let i = (buffer as NSString).range(of: marker).location
    precondition(Path.logicalLine(buffer, at: i).flatMap { Path.find($0.0, at: $0.1, relativeTo: base) }?.path == expected?.path, line)
}
terminal("ls ./sample/hello.txt","hello",nested)
terminal("sample/hello.txt","sample",nested)
terminal("./sample/","sample",sub)
terminal("../보고서\\ 1.txt","보고서",file,base:sub)
terminal("sample/hello.txt","hello",nil,base:nil)
terminal("https://host.invalid/sample/hello.txt","hello",nil)
terminal("sample/missing.txt","sample",nil)
terminal("cat \(nested.path)","hello",nested)
terminal("cat \(nested.path)","cat",nil)
terminal("sample/\nhello.txt","hello",nil)
precondition(Path.terminalDirectory(root.absoluteString)?.path == root.path)
precondition(Path.terminalDirectory("file://foreign.invalid/tmp/") == nil)

let longDir = root.appendingPathComponent(String(repeating: "segment/",count:45))
try FileManager.default.createDirectory(at: longDir, withIntermediateDirectories:true)
let wrapped = longDir.appendingPathComponent("wrapped.txt")
try Data().write(to: wrapped)
let output = "📄  " + wrapped.path + "\r\nnext line"
for position in [5, 80, 160, 240, 320, (output as NSString).range(of: "wrapped").location] {
    let row = Path.logicalLine(output, at:position)!
    precondition(Path.find(row.0, at:row.1)?.path == wrapped.path)
}
precondition(Path.logicalLine(root.path, at:3, clippedEnd:true) == nil)
precondition(Path.logicalLine(root.path, at:3, clippedStart:true) == nil)
precondition(Path.logicalLine("a\r\nb", at:1) == nil)
precondition(Path.logicalLine("a\nb\nc", at:2, clippedStart:true, clippedEnd:true)?.0 == "b")
// A directory prefix at the right edge must not become the drag target.
let gridWidth = root.path.utf16.count
var remaining = wrapped.path[...]
var rows = [(String, CGFloat)]()
while !remaining.isEmpty {
    let part = String(remaining.prefix(gridWidth))
    rows.append((part, CGFloat(part.utf16.count * 8)))
    remaining = remaining.dropFirst(part.count)
}
rows.append(("", 0))
let canvas = CGRect(x: 20, y: 10, width: gridWidth * 8, height: rows.count * 16)
for index in 0..<(rows.count-1) {
    let p = CGPoint(x: 23, y: 18 + index*16)
    precondition(Path.gridPath(point:p, canvas:canvas, count:rows.count) { rows[$0] }?.path == wrapped.path)
}
precondition(Path.gridPath(point:.init(x:23,y:18),canvas:canvas,count:1) { rows[$0] } == nil)
let row = "/tmp /System"
let testBounds = CGRect(x: 0, y: 0, width: 120, height: 16)
precondition(Path.atPoint(row, box: testBounds, point: .init(x: 15, y: 8))?.path == "/tmp")
precondition(Path.atPoint(row, box: testBounds, point: .init(x: 90, y: 8))?.path == "/System")
precondition(Path.atPoint(row, box: testBounds, point: .init(x: 90, y: 25)) == nil)
precondition(Path.atPoint("/tmp\n/System", box: testBounds, point: .init(x: 15, y: 8)) == nil)
precondition(Path.localTarget(file.absoluteString)?.path == file.path)
precondition(Path.localTarget(file.path)?.path == file.path)
for bad in ["file://remote.invalid/tmp", "//remote/share", "https://host/tmp", "file:///tmp?foo",
            "file:///tmp#fragment", "Open /tmp", "/tmp\n/System", "/tmp/not-found-\(UUID())"] {
    precondition(Path.localTarget(bad) == nil)
}
precondition(Path.labelOffset(0, frame:testBounds, point:.init(x:90,y:8)) == nil)
precondition(Path.labelOffset(0, frame:testBounds, point:.init(x:3,y:8)) == 0)
precondition(Path.labelOffset(5, frame:testBounds, point:.init(x:90,y:8)) == 5)
print("Path, pointer, local link and terminal grid checks passed")

var search = PathLookup(.init(x:90,y:8))
search.remember(help: root.path)
search.remember(link: file.absoluteString)
precondition(search.fallback()?.path == file.path)
precondition(search.line(row, at: 1, directory: nil)?.path == "/tmp")
precondition(search.label(row, offset: nil, frame: testBounds) { _ in nil }?.path == "/System")
precondition(search.fallback() == nil)
var missing = PathLookup(.zero)
missing.remember(link: file.absoluteString, help: root.path)
precondition(missing.line(root.path + "/gone.txt", at: 2, directory: nil) == nil)
precondition(missing.fallback() == nil)
print("Path lookup checks passed")
