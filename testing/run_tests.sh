#!/usr/bin/env bash
# Run the gdUnit4 test suite headlessly.
# Exit code: 0 = all tests passed; non-zero = errors/failures.
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT_BIN="${GODOT_BIN:-godot}"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
	echo "Godot binary not found: '$GODOT_BIN'. Set GODOT_BIN to a Godot 4.7.2 binary (e.g. GODOT_BIN=/opt/godot/godot4.7.2 ./testing/run_tests.sh)." >&2
	exit 2
fi

mkdir -p testing/results testing/logs

# First import pass builds the .godot cache and the global script class list
# (required for `extends GdUnitTestSuite` to resolve in headless mode).
"$GODOT_BIN" --headless --import --path . >/dev/null 2>&1 || true

set +e
"$GODOT_BIN" --headless --path . \
	-s res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
	-a res://testing/tests \
	-rd res://testing/results \
	-c \
	--ignoreHeadlessMode \
	2>&1 | tee testing/logs/tests.log
GODOT_EXIT="${PIPESTATUS[0]}"
set -e

exit "$GODOT_EXIT"
