#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/modules
export CLANG_MODULE_CACHE_PATH="$PWD/.build/modules"
swiftc -swift-version 5 -parse-as-library src/Power.swift tests/PowerTests.swift -o .build/test
.build/test
plutil -lint Resources/Info.plist
if [[ "${1:-}" = "--render" ]]; then
  swiftc -swift-version 5 -DRENDER_PREVIEW -parse-as-library src/*.swift scripts/Render.swift -o .build/render
  .build/render
fi
