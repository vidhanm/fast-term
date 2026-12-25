#!/usr/bin/env bash
# Make dist/fast-term.app from build/fast-term. The signature is ad-hoc: valid on this Mac, not notarized.
#
# Usage: scripts/package-mac.sh [--dev | --no-build] [--install]
#   --dev        package a dev build instead of a release build
#   --no-build   package the build/fast-term that is already there
#   --install    also copy the app to ~/Applications
set -euo pipefail

die() { printf 'package-mac.sh: %s\n' "$*" >&2; exit 1; }

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
BIN="$ROOT/build/fast-term"
APP="$ROOT/dist/fast-term.app"
BUNDLE_ID=com.vidhanm.fast-term
MIN_MACOS=15.0

BUILD=1
BUILD_ARGS=()
INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --dev) BUILD_ARGS=(--dev) ;;
    --no-build) BUILD=0 ;;
    --install) INSTALL=1 ;;
    -h|--help) sed -n '2,7s/^# \{0,1\}//p' "$0"; exit 0 ;;
    *) die "unknown option: $arg" ;;
  esac
done

[[ "$(uname -s)" == Darwin ]] || die "macOS is required"
if [[ "$BUILD" == 1 ]]; then
  # macOS bash 3.2 rejects "${empty[@]}" under set -u.
  MACOSX_DEPLOYMENT_TARGET="$MIN_MACOS" "$ROOT/scripts/build.sh" ${BUILD_ARGS[@]+"${BUILD_ARGS[@]}"}
fi
[[ -x "$BIN" ]] || die "no binary at $BIN"

VERSION="$("$BIN" --version | awk '{print $2}')"
[[ "$VERSION" =~ ^[0-9]+(\.[0-9]+)*$ ]] || die "unexpected version: $VERSION"

mkdir -p "$ROOT/dist"
TMP="$(mktemp -d "$ROOT/dist/tmp.XXXXXX")"
INSTALL_TMP=""
trap 'rm -rf "$TMP" ${INSTALL_TMP:+"$INSTALL_TMP"}' EXIT
CONTENTS="$TMP/fast-term.app/Contents"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources" "$TMP/AppIcon.iconset"
install -m 755 "$BIN" "$CONTENTS/MacOS/fast-term"
install -m 644 "$ROOT/LICENSE" "$ROOT/LICENSE-bterm" "$CONTENTS/Resources/"

for px in 16 32 128 256 512; do
  sips -z $px $px "$ROOT/assets/icon.png" --out "$TMP/AppIcon.iconset/icon_${px}x${px}.png" >/dev/null
  sips -z $((px * 2)) $((px * 2)) "$ROOT/assets/icon.png" --out "$TMP/AppIcon.iconset/icon_${px}x${px}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/AppIcon.iconset" -o "$CONTENTS/Resources/AppIcon.icns"

cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleDisplayName</key><string>fast-term</string>
  <key>CFBundleExecutable</key><string>fast-term</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>fast-term</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
  <key>NSAppleEventsUsageDescription</key><string>A shell or an agent in a tab wants to control other apps.</string>
  <key>NSDesktopFolderUsageDescription</key><string>A shell or an agent in a tab wants to read the Desktop folder.</string>
  <key>NSDocumentsFolderUsageDescription</key><string>A shell or an agent in a tab wants to read the Documents folder.</string>
  <key>NSDownloadsFolderUsageDescription</key><string>A shell or an agent in a tab wants to read the Downloads folder.</string>
  <key>NSMicrophoneUsageDescription</key><string>A shell or an agent in a tab wants to use the microphone.</string>
  <key>NSNetworkVolumesUsageDescription</key><string>A shell or an agent in a tab wants to read network volumes.</string>
  <key>NSRemovableVolumesUsageDescription</key><string>A shell or an agent in a tab wants to read removable volumes.</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSSupportsAutomaticGraphicsSwitching</key><true/>
</dict>
</plist>
PLIST
plutil -lint -s "$CONTENTS/Info.plist"

codesign --force --sign - --identifier "$BUNDLE_ID" "$TMP/fast-term.app"
codesign --verify --deep --strict "$TMP/fast-term.app"
rm -rf "$APP"
mv "$TMP/fast-term.app" "$APP"
echo "packaged: $APP ($VERSION)"

if [[ "$INSTALL" == 1 ]]; then
  DEST="$HOME/Applications/fast-term.app"
  mkdir -p "$HOME/Applications"
  # Copy beside the destination first, so a failed copy leaves the old app in place.
  INSTALL_TMP="$(mktemp -d "$HOME/Applications/.fast-term.XXXXXX")"
  ditto "$APP" "$INSTALL_TMP/fast-term.app"
  codesign --verify --deep --strict "$INSTALL_TMP/fast-term.app"
  rm -rf "$DEST"
  mv "$INSTALL_TMP/fast-term.app" "$DEST"
  echo "installed: $DEST"
fi
