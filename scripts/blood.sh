#!/usr/bin/env bash
# Run the project's Blood compiler: $BLOOD if set, else the one from scripts/setup.sh.
# Example: scripts/blood.sh test
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
BLOOD_BIN="${BLOOD:-$ROOT/.toolchain/blood-0.0.23/blood}"
if [[ ! -x "$BLOOD_BIN" ]]; then
  echo "No Blood compiler at $BLOOD_BIN. Run scripts/setup.sh first." >&2
  exit 1
fi
# "local" keeps this binary in charge; without it the compiler can switch to one in ~/.blood.
export BLOOD_TOOLCHAIN=local
cd "$ROOT"
exec "$BLOOD_BIN" "$@"
