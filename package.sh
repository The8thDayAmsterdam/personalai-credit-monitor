#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
umask 022
mkdir -p build dist
work=$(mktemp -d "$PWD/build/package.XXXXXX")
src=.
app="PersonalAI Credit Monitor.app"
root="$work/root"
mkdir "$root"
ditto "$src/dist/$app" "$root/$app"
diff -qr "$src/dist/$app" "$root/$app"
chmod -R u=rwX,go=rX "$root/$app"
codesign --verify --deep --strict "$root/$app"
sips -z 92 92 "$src/Assets/CreditMonitor.png" --out Resources/Logo.png >/dev/null
chmod 644 Resources/*
pkgbuild --analyze --root "$root" "$work/components.plist"
pb=/usr/libexec/PlistBuddy
"$pb" -c 'Add :0:BundleIsRelocatable bool false' -c 'Set :0:BundleOverwriteAction upgrade' "$work/components.plist"
cat "$work/components.plist"
pkgbuild --root "$root" --ownership recommended --component-plist "$work/components.plist" --identifier org.personalai.creditmonitor.standalone.pkg --version 0.4.1 --install-location /Applications "$work/monitor.pkg"
xmllint --noout Distribution.xml
productbuild --distribution Distribution.xml --resources Resources --package-path "$work" "$work/monitor-final.pkg"
pkgutil --expand-full "$work/monitor-final.pkg" "$work/check"
cat "$work/check/monitor.pkg/PackageInfo"
diff -qr "$root" "$work/check/monitor.pkg/Payload"
codesign --verify --deep --strict --verbose=2 "$work/check/monitor.pkg/Payload/$app"
test ! -e "$work/check/monitor.pkg/Scripts"
installer -showChoicesXML -pkg "$work/monitor-final.pkg" -target / > "$work/choices.plist"
plutil -lint "$work/choices.plist"
installer -dominfo -pkg "$work/monitor-final.pkg" | tee "$work/domains"
grep -q CurrentUserHome "$work/domains"
grep -q LocalSystem "$work/domains"
installer -showChoicesXML -pkg "$work/monitor-final.pkg" -target CurrentUserHomeDirectory > "$work/home.plist"
plutil -lint "$work/home.plist"
cp "$work/monitor-final.pkg" dist/PersonalAI-Credit-Monitor-0.4.1-arm64.pkg
shasum -a 256 dist/*.pkg > SHA256SUMS
cat SHA256SUMS
