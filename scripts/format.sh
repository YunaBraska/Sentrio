#!/bin/sh
set -eu

if ! command -v swiftformat >/dev/null 2>&1; then
    echo "swiftformat is required. Install it with: brew install swiftformat" >&2
    exit 1
fi

case "$*" in
    ""|--lint) ;;
    *) echo "Usage: $0 [--lint]" >&2; exit 64 ;;
esac
if swiftformat --rules | grep -q '^[[:space:]]*repeatedGuard[[:space:]]'; then
    set -- "$@" --disable repeatedGuard
fi
swiftformat "$@" Package.swift Sources Tests
