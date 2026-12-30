#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
CORE_FILES="$(find Core/Sources/WishgroveCore -name '*.swift' | sort)"
APP_FILES="$(find Wishgrove -name '*.swift' | sort)"

echo "== Type-check WishgroveCore =="
SDKROOT="$SDK_PATH" swiftc -typecheck \
  -target x86_64-apple-macosx13.0 \
  $CORE_FILES

echo "== Type-check SwiftUI shell against macOS SDK =="
SDKROOT="$SDK_PATH" swiftc -typecheck \
  -target x86_64-apple-macosx13.0 \
  $CORE_FILES $APP_FILES

echo "== Runtime smoke =="
TMP_BIN="$(mktemp -d)/wishgrove-smoke"
SDKROOT="$SDK_PATH" swiftc \
  -target x86_64-apple-macosx13.0 \
  $CORE_FILES Tools/RuntimeSmoke/main.swift \
  -o "$TMP_BIN"
"$TMP_BIN"

echo "All available local checks passed."
