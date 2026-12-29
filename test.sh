#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build
compile_test() {
  xcrun swiftc -swift-version 5 -target arm64-apple-macos14.0 \
    -module-cache-path "$PWD/.build/modules" Sources/Recorder.swift Sources/Media.swift \
    "Tests/$1.swift" -o ".build/$1"
}
compile_test Tests
.build/Tests "$PWD/.build/sample.gif"
if [[ "${1:-}" == "--ui" ]]; then
  compile_test BorderTests
  .build/BorderTests
fi
