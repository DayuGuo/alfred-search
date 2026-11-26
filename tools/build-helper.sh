#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
exec /usr/bin/clang -Os -Wall -Werror -mmacosx-version-min=12.0 \
    -arch arm64 -arch x86_64 -fobjc-arc -framework Cocoa -framework ApplicationServices \
    tools/kagi-visible.m -o workflow/Search.alfredui/scripts/kagi-visible
