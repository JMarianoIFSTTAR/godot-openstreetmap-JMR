#!/usr/bin/env bash
# Run the addon and demo/host gdUnit4 suites and the demo-switch smoke test headlessly.
# Exit code: 0 = all checks passed; non-zero = errors/failures in any check.
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT_BIN="${GODOT_BIN:-/snap/bin/godot-4}"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
	echo "Godot binary not found: '$GODOT_BIN'. Set GODOT_BIN to a Godot 4 binary (local default: /snap/bin/godot-4)." >&2
	exit 2
fi

mkdir -p testing/results testing/logs

OVERALL_EXIT=0
GODOT_BIN="$GODOT_BIN" addons/openstreetmap/testing/run_tests.sh || OVERALL_EXIT=$?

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
if [[ "$GODOT_EXIT" -ne 0 && "$OVERALL_EXIT" -eq 0 ]]; then
	OVERALL_EXIT="$GODOT_EXIT"
fi

set +e
"$GODOT_BIN" --headless --path . \
	--script res://testing/smoke/demo_switch_smoke.gd \
	2>&1 | tee testing/logs/demo-switch-smoke.log
SMOKE_EXIT="${PIPESTATUS[0]}"
set -e
if grep -qE 'SCRIPT ERROR|ERROR:|WARNING:' testing/logs/demo-switch-smoke.log; then
	if [[ "$SMOKE_EXIT" -eq 0 ]]; then
		SMOKE_EXIT=1
	fi
fi
if [[ "$SMOKE_EXIT" -ne 0 && "$OVERALL_EXIT" -eq 0 ]]; then
	OVERALL_EXIT="$SMOKE_EXIT"
fi

exit "$OVERALL_EXIT"
