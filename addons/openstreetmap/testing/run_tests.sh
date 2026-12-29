#!/usr/bin/env bash
# Run the addon-owned gdUnit4 suite in the host Godot project.
# gdUnit4 is a development dependency and must be installed at addons/gdUnit4.
set -euo pipefail

cd "$(dirname "$0")/../../.."

GODOT_BIN="${GODOT_BIN:-/snap/bin/godot-4}"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
	echo "Godot binary not found: '$GODOT_BIN'. Set GODOT_BIN to a Godot 4 binary (local default: /snap/bin/godot-4)." >&2
	exit 2
fi
if [[ ! -f addons/gdUnit4/bin/GdUnitCmdTool.gd ]]; then
	echo "gdUnit4 development dependency not found at addons/gdUnit4/." >&2
	exit 2
fi

mkdir -p addons/openstreetmap/testing/results addons/openstreetmap/testing/logs

# Build the .godot cache and global script class list before headless execution.
"$GODOT_BIN" --headless --import --path . >addons/openstreetmap/testing/logs/import.log 2>&1 || true

set +e
"$GODOT_BIN" --headless --path . \
	-s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
	-a res://addons/openstreetmap/testing/tests \
	-rd res://addons/openstreetmap/testing/results \
	-c \
	--ignoreHeadlessMode \
	2>&1 | tee addons/openstreetmap/testing/logs/tests.log
GODOT_EXIT="${PIPESTATUS[0]}"
set -e

exit "$GODOT_EXIT"
