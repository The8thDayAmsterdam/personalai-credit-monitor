#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -f "$work/runtime.tar.gz" "$work/codex"; rmdir "$work"' EXIT
if (( $# == 1 )); then
  cp "$1" "$work/runtime.tar.gz"
elif (( $# == 0 )); then
  curl --proto '=https' --proto-redir '=https' -fL 'https://github.com/openai/codex/releases/download/rust-v0.178.0/codex-package-aarch64-apple-darwin.tar.gz' -o "$work/runtime.tar.gz"
else
  exit 2
fi
(
  cd "$work"
  echo 'a039520624ee9051173c11d88c46a3623d8820e17315176586573b2d3b651f8a  runtime.tar.gz' | shasum -a 256 -c -
  tar -xOf runtime.tar.gz bin/codex > codex
  echo '0c74a23811249746933bfb63fa345d14486cd88f199701b600ea503466e27532  codex' | shasum -a 256 -c -
  chmod 755 codex
  codesign --verify --strict codex
)
mkdir -p Vendor
install -m 755 "$work/codex" Vendor/codex
