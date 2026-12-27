#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT_BIN="${GODOT_BIN:-godot}"
LINTER_SCRIPT="res://addons/gdscript-linter/analyzer/analyze-cli.gd"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
    echo "Godot binary not found: '$GODOT_BIN'. Set GODOT_BIN to a Godot 4.7.2 binary." >&2
    exit 127
fi

if [ ! -f "addons/gdscript-linter/analyzer/analyze-cli.gd" ]; then
    echo "GDScript Linter not found. Install addons/gdscript-linter before running this script." >&2
    exit 69
fi

if [ "$#" -eq 0 ]; then
    set -- --clickable
fi

"$GODOT_BIN" --headless --path . --script "$LINTER_SCRIPT" -- "$@"
