// Build and sign this local utility with the same identity on each use.
// Only the public key and detached signatures leave the release Mac.
import Foundation
import Security
import CryptoKit

let tag = Data("org.pathgrab.desktop.update-signing.v1".utf8)
let args = CommandLine.arguments
guard args.count == 2 else { fatalError("Usage: SignUpdates --init | path/to/SHA256SUMS.txt") }
let query: [CFString: Any] = [
    kSecClass: kSecClassKey, kSecAttrApplicationTag: tag,
    kSecAttrKeyClass: kSecAttrKeyClassPrivate, kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom,
    kSecReturnRef: true
]
var item: CFTypeRef?
let status = SecItemCopyMatching(query as CFDictionary, &item)
var failure: Unmanaged<CFError>?
let key: SecKey
if status == errSecItemNotFound && args[1] == "--init" {
    let attrs: [CFString: Any] = [
        kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256,
        kSecPrivateKeyAttrs: [
            kSecAttrApplicationTag: tag, kSecAttrLabel: "PathGrab Update Signing",
            kSecAttrIsPermanent: true, kSecAttrIsExtractable: false
        ] as [CFString: Any]
    ]
    guard let created = SecKeyCreateRandomKey(attrs as CFDictionary, &failure) else {
        throw failure!.takeRetainedValue()
    }
    key = created
} else {
    guard status == errSecSuccess else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
    key = item as! SecKey
}
guard let pub = SecKeyCopyPublicKey(key),
      let bytes = SecKeyCopyExternalRepresentation(pub, &failure) else { fatalError("Public key unavailable") }
let publicKey = try P256.Signing.PublicKey(x963Representation: bytes as Data)
print(publicKey.derRepresentation.base64EncodedString())
if args[1] != "--init" {
    let file = URL(fileURLWithPath: args[1])
    guard file.lastPathComponent == "SHA256SUMS.txt" else { fatalError("Expected SHA256SUMS.txt") }
    let data = try Data(contentsOf: file)
    guard let signature = SecKeyCreateSignature(key, .ecdsaSignatureMessageX962SHA256, data as CFData, &failure) else {
        throw failure!.takeRetainedValue()
    }
    let sig = try P256.Signing.ECDSASignature(derRepresentation: signature as Data)
    guard publicKey.isValidSignature(sig, for: data) else { fatalError("Signature verification failed") }
    try sig.derRepresentation.write(to: file.appendingPathExtension("sig"), options: .atomic)
}
