#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/cache
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
swiftc -swift-version 5 Sources/Core/*.swift Sources/App/Monitor.swift Tests/Integration/main.swift -o build/integration
build/integration
