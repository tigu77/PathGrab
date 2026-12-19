#!/bin/sh
# Pass a signed app bundle, or use the local build.
set -eu
app=${1:-build/PathGrab.app}
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
sh tools/check-mac.sh "$app"
test -x packaging/scripts/postinstall
mkdir -p build dist
stage=$(mktemp -d build/pkg.XXXXXX)
mkdir -p "$stage/root"
ditto "$app" "$stage/root/PathGrab.app"
pkgbuild --analyze --root "$stage/root" "$stage/components.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$stage/components.plist"
pkgbuild --scripts packaging/scripts --root "$stage/root" --component-plist "$stage/components.plist" \
  --identifier org.pathgrab.desktop.pkg --version "$version" --install-location /Applications \
  --ownership preserve "$stage/PathGrabCore.pkg"
cat > "$stage/distribution.xml" <<XML
<installer-gui-script minSpecVersion="2">
  <title>PathGrab $version</title>
  <options customize="never" require-scripts="false" hostArchitectures="arm64,x86_64"/>
  <domains enable_anywhere="false" enable_currentUserHome="true" enable_localSystem="false"/>
  <allowed-os-versions><os-version min="13.0"/></allowed-os-versions>
  <choices-outline><line choice="pathgrab"/></choices-outline>
  <choice id="pathgrab" visible="false"><pkg-ref id="org.pathgrab.desktop.pkg"/></choice>
  <pkg-ref id="org.pathgrab.desktop.pkg" version="$version">PathGrabCore.pkg</pkg-ref>
</installer-gui-script>
XML
productbuild --distribution "$stage/distribution.xml" --package-path "$stage" \
  "dist/PathGrab-$version-macOS-universal.pkg"
