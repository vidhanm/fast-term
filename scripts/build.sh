#!/usr/bin/env bash
# Build build/fast-term.
# Usage: scripts/build.sh [--dev]    release is the default; --dev builds faster and runs slower
# BLOOD=<path> selects another compiler.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
OUT="$ROOT/build/fast-term"
ARGS=(build fast_term.main -o "$OUT")
case "${1:-}" in
  "") ;;
  --dev) ARGS+=(--dev) ;;
  *) echo "usage: scripts/build.sh [--dev]" >&2; exit 2 ;;
esac

mkdir -p "$ROOT/build"
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-15.0}"
"$ROOT/scripts/blood.sh" "${ARGS[@]}"
echo "built: $OUT"
