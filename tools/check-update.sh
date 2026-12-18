#!/bin/sh
# Check both directions, including the old build's requirement on the new code.
set -eu
requirement() {
    /usr/bin/codesign -d -r- "$1" 2>&1 | sed -n 's/^designated => //p'
}
check() {
    rule=$(requirement "$1")
    case "$rule" in
        ""|*cdhash*) echo "Missing or ad hoc identity: $1" >&2; exit 1 ;;
    esac
    /usr/bin/codesign --verify --strict -R="$rule" "$2"
}
check "$1" "$2"
check "$2" "$1"
echo "Both builds satisfy each other's designated requirements."
