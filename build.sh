#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
app="${OUTPUT_DIR:-dist}/PersonalAI Credit Monitor.app"
bin="$app/Contents/MacOS/CreditMonitor"
echo '0c74a23811249746933bfb63fa345d14486cd88f199701b600ea503466e27532  Vendor/codex' | shasum -a 256 -c -
mkdir -p "$app/Contents/Helpers" "$app/Contents/Resources/Codex"
install -m 755 Vendor/codex "$app/Contents/Helpers/codex"
cmp Vendor/codex "$app/Contents/Helpers/codex"
cp Legal/LICENSE Legal/NOTICE "$app/Contents/Resources/Codex/"
mkdir -p build/cache "$app/Contents/MacOS" "$app/Contents/Resources"
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
flags=(-swift-version 5 -target arm64-apple-macosx13.0)
swiftc $flags Sources/Core/*.swift Tests/main.swift -o build/tests
build/tests
plutil -lint Info.plist
/bin/zsh Assets/icon.sh
cp build/CreditMonitor.icns "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
swiftc $flags -O Sources/Core/*.swift Sources/App/*.swift -framework AppKit -framework SwiftUI -o "$bin"
codesign --force --sign - "$app"
codesign --verify --strict --verbose "$app"
lipo -archs "$bin"

cmp Vendor/codex "$app/Contents/Helpers/codex"
