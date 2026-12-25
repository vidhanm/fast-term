#!/usr/bin/env bash
# Get the pinned Blood toolchain into .toolchain/ in this repository, and the packages in package.lock
# into Blood's cache (~/.cache/blood). ~/.blood, PATH and your shell files do not change.
#
# Usage: scripts/setup.sh [ARCHIVE]
#   ARCHIVE   use this downloaded archive (also: BLOOD_ARCHIVE). The checksum is still checked.
set -euo pipefail

VERSION=0.0.23
ASSET="blood-$VERSION-macos-arm64.tar.gz"
SHA256=f211878a859e2c230a952092a10b07979783afc18d68ab321f4ea927c3e34355
URL="https://github.com/anomalyco/blood/releases/download/v$VERSION/$ASSET"

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
DEST="$ROOT/.toolchain/blood-$VERSION"
ARCHIVE="${1:-${BLOOD_ARCHIVE:-}}"

die() { printf 'setup.sh: %s\n' "$*" >&2; exit 1; }

[[ "$(uname -sm)" == "Darwin arm64" ]] || die "fast-term builds only on macOS arm64"

fetch_packages() { BLOOD="$DEST/blood" "$ROOT/scripts/blood.sh" pkg fetch; }

# The folder appears by rename after the checksum passes, so its presence means a complete install.
if [[ -x "$DEST/blood" && -s "$DEST/std-store/sysroot.k2" ]]; then
  echo "Blood $VERSION is ready: $DEST"
  fetch_packages
  exit 0
fi

mkdir -p "$ROOT/.toolchain"
TMP="$(mktemp -d "$ROOT/.toolchain/tmp.XXXXXX")"
# The archive can hold read-only folders, which rm cannot empty.
trap 'chmod -R u+w "$TMP" 2>/dev/null || true; rm -rf "$TMP"' EXIT

if [[ -z "$ARCHIVE" ]]; then
  ARCHIVE="$TMP/$ASSET"
  echo "Downloading $URL"
  curl -fL --proto '=https' --retry 3 --progress-bar "$URL" -o "$ARCHIVE"
fi
[[ -f "$ARCHIVE" ]] || die "no such archive: $ARCHIVE"
echo "$SHA256  $ARCHIVE" | shasum -a 256 -c - >/dev/null || die "checksum mismatch: $ARCHIVE"

mkdir "$TMP/install"
tar -xzf "$ARCHIVE" -C "$TMP/install"
[[ -x "$TMP/install/blood" && -s "$TMP/install/std-store/sysroot.k2" ]] || die "the archive is incomplete"
if [[ -e "$DEST" ]]; then
  chmod -R u+w "$DEST"
  rm -rf "$DEST"
fi
mv "$TMP/install" "$DEST"
echo "Installed Blood $VERSION: $DEST"
fetch_packages
