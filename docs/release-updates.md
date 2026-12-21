# Signing PathGrab updates

The updater trusts the P-256 public key in both clients. It verifies a detached ECDSA signature over the exact bytes of `SHA256SUMS.txt` with SHA-256, then verifies the digest for the expected platform and version before starting the installer. The signature uses ASN.1 DER. This check is independent of Apple notarization and Windows Authenticode.

## Prepare a release on the signing Mac

1. Build the Mac PKG and ZIP. Download the Windows installer from the tested commit. Check their embedded versions and put only these three files in a fresh directory.
2. Generate and sign the checksum file from the repository root. Set the version to the release being prepared.

```sh
version=1.0.3
dir="$PWD/dist/release-$version"
(cd "$dir" && shasum -a 256 "PathGrab-$version-Windows-x64-Setup.exe" "PathGrab-$version-macOS-universal.pkg" "PathGrab-$version-macOS-universal.zip" > SHA256SUMS.txt)
make sign-updates RELEASE_DIR="$dir"
```

3. Upload the three files, `SHA256SUMS.txt` and `SHA256SUMS.txt.sig` to a draft on the matching `vMAJOR.MINOR.PATCH` tag. Verify all five uploads before marking it stable and latest. Do not edit the checksum file after signing. Missing or invalid signatures block in-app installation.

The signing utility uses the original Mac login keychain. Keep the existing signer identity in the ignored local Makefile. Never export the private key to CI. For a new independent fork, run `make update-signer` and `build/SignUpdates --init` once, embed the printed public key in both clients, change the repository URLs, and replace the test fixtures. Key rotation requires shipping a trusted transition build before losing the old key. If that key is lost, distribute a new trusted build manually.
