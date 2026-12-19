#!/bin/sh
set -eu
app=${1:-build/PathGrab.app}
bin="$app/Contents/MacOS/PathGrab"
min=$(plutil -extract LSMinimumSystemVersion raw "$app/Contents/Info.plist")
test "$min" = 13.0
codesign --verify --strict --all-architectures "$app"
for arch in arm64 x86_64; do
    actual=$(otool -arch "$arch" -l "$bin" | awk '$1 == "minos" { print $2 }')
    echo "$arch minimum macOS: $actual (expected $min)"
    test "$actual" = "$min"
done
