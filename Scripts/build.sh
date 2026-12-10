#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-14.0}"

echo "==> Building OpenTab"
swift build -c release --product OpenTab

BIN="$(swift build -c release --show-bin-path)/OpenTab"
if [[ ! -x "$BIN" ]]; then
  echo "Build failed: missing $BIN" >&2
  exit 1
fi

APP="$ROOT/dist/OpenTab.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN" "$APP/Contents/MacOS/OpenTab"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
echo -n 'APPL????' > "$APP/Contents/PkgInfo"

if [[ -f "$ROOT/Resources/AppIcon.icns" ]]; then
  cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

swift "$ROOT/Scripts/make-icon.swift" "$APP/Contents/Resources" || true
rm -rf "$APP/Contents/Resources/AppIcon.iconset"

ENTITLEMENTS="$ROOT/Resources/OpenTab.entitlements"
IDENTITY="$("$ROOT/Scripts/ensure-dev-cert.sh")"
codesign --force --sign "$IDENTITY" --timestamp=none --entitlements "$ENTITLEMENTS" "$APP" >/dev/null

echo "==> Built $APP (signed: $IDENTITY)"
echo "    open \"$APP\""
