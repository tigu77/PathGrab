import Cocoa
import CryptoKit

func reject(_ action: () throws -> Void) {
    do { try action(); fatalError("Accepted an invalid update") } catch {}
}
func release(_ tag: String, prerelease: Bool = false) -> Data {
    Data("{\"tag_name\":\"\(tag)\",\"draft\":false,\"prerelease\":\(prerelease)}".utf8)
}
for (tag, expected) in [("v1.0.2",nil),("v1.0.0",nil),("v1.0.10","1.0.10")] {
    let result = try Update.newer(release(tag), current: "1.0.2")
    precondition(result == expected)
}
for tag in ["v1.2.3-beta", "v1.2.3/other", "1.2.3", "v1.2.03", "v1.2"] {
    reject { _ = try Update.newer(release(tag), current: "1.0.2") }
}
reject { _ = try Update.newer(release("v1.0.3", prerelease: true), current: "1.0.2") }
let path = URL(fileURLWithPath: "tests/update/SHA256SUMS.txt")
var sums = try Data(contentsOf: path)
var signature = try Data(contentsOf: path.appendingPathExtension("sig"))
let name = Update.installer("1.0.2")
let hash = try Update.expected(sums, signature, name: name)
precondition(hash == "de564568ff4a22c02292e8306088c6de25cb7f56b6794b45882260e8290062cc")
reject { _ = try Update.expected(sums, signature, name: Update.installer("1.0.3")) }
sums[0] ^= 1
reject { _ = try Update.expected(sums, signature, name: name) }
sums[0] ^= 1
signature[signature.count - 1] ^= 1
reject { _ = try Update.expected(sums, signature, name: name) }
reject { try Update.verify(path, hash: hash) }
print("Version, signature, package and tamper checks passed")
if CommandLine.arguments.contains("--live") {
    let session = URLSession(configuration: .ephemeral)
    let data = try await Update.metadata(Update.latest, session: session)
    let latest = try Update.newer(data, current: "0.0.0")!
    print("GitHub latest:", latest)
    let remote = try await Update.download(Update.releases + "v1.0.2/" + name, session: session, limit: 64000000)
    defer { try? FileManager.default.removeItem(at: remote) }
    try Update.verify(remote, hash: hash)
    print("Public Mac installer verified against signed fixture")
}
if CommandLine.arguments.contains("--ci-reinstall") {
    precondition(ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true")
    try Update.install(URL(fileURLWithPath: CommandLine.arguments[2]))
    try Update.reopenAfterExit(of: Int32(CommandLine.arguments[3])!)
}
