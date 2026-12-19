#!/bin/sh
# Never replace an existing installation or change anyone's login items.
set -eu
app="$HOME/Applications/PathGrab.app"
test "${GITHUB_ACTIONS:-}" = true
test ! -e "$app"
sw_vers
uname -m
sh packaging/mac.sh
version=$(plutil -extract CFBundleShortVersionString raw build/PathGrab.app/Contents/Info.plist)
pkg="$PWD/dist/PathGrab-$version-macOS-universal.pkg"
/usr/sbin/installer -pkg "$pkg" -target CurrentUserHomeDirectory
sh tools/check-mac.sh "$app"
cmp build/PathGrab.app/Contents/MacOS/PathGrab "$app/Contents/MacOS/PathGrab"
# A clean runner stops at the permission explanation. No permission is granted.
for i in 1 2 3 4 5 6 7 8 9 10; do
    sleep 1
    pid=$(pgrep -u "$(id -u)" -fx "$app/Contents/MacOS/PathGrab" || true)
    if [ -n "$pid" ]; then
        sleep 2
        kill -0 "$pid"
        echo "PathGrab $version started after installation on $(sw_vers -productVersion) $(uname -m)"
        kill "$pid"
        exit 0
    fi
done
echo "PathGrab did not start after installation" >&2
exit 1
