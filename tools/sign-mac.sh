#!/bin/sh
set -eu
app=$1
identity=$2
if [ -z "$identity" ]; then
    echo "Signing identity is empty. Check Signing.local.mk." >&2
    exit 1
fi
if [ "$identity" = "-" ]; then
    echo "Ad hoc build: macOS may ask for Accessibility again after updates." >&2
fi
/usr/bin/codesign --force --sign "$identity" "$app"
/usr/bin/codesign --verify --strict "$app"
/usr/bin/codesign -d -r- "$app"
