#!/usr/bin/env bash
# Bot playtest: random-walks every dialogue as three builds. See game/tests/playtest.gd.
# Usage: tools/playtest.sh [--runs=N] [--only=<dialogue id substring>]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/c/Users/ringd/tools/godot/4.7/Godot_v4.7-stable_win64_console.exe}"
"$GODOT" --headless --path game --import >/dev/null 2>&1 || true
"$GODOT" --headless --path game --script res://tests/playtest.gd -- "$@"
