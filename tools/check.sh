#!/bin/bash
# The one check to run before a commit or a pull request. No window, no sound.
#   tools/check.sh          content, scripts, and movement in both towns
#   tools/check.sh --quick  content and scripts only
# Ends with "CHECK OK", or shows what failed and exits 1. Logs: build/check/
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
LOGS=build/check
mkdir -p "$LOGS"
rm -f "$LOGS"/*.log
FAILED=0

fail() { # name, log
	echo "FAILED: $1 ($2)"
	grep -E 'SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|^ *- |^FAIL|MOVEMENT' "$2" | head -15
	FAILED=1
}

python3 tools/check_content.py >"$LOGS/content.log" 2>&1 || fail content "$LOGS/content.log"

# A fresh checkout: the first import complains about files that it is only just importing.
[ -d .godot/imported ] || "$GODOT" --headless --path . --import --quit >/dev/null 2>&1

"$GODOT" --headless --path . --import --quit >"$LOGS/scripts.log" 2>&1 &&
	"$GODOT" --headless --audio-driver Dummy --path . --script res://tools/check_scripts.gd >>"$LOGS/scripts.log" 2>&1
CODE=$?
if [ $CODE -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error|Compile Error|Failed to load script' "$LOGS/scripts.log"; then
	fail scripts "$LOGS/scripts.log"
fi

# Movement needs scripts that load; four runs at a time, so the computer stays usable.
if [ $FAILED -eq 0 ] && [ "${1:-}" != "--quick" ]; then
	RUNS="ukraine:things ukraine:tour ukraine:drive ukraine:bridges ukraine:ball ukraine:together ukraine:toys"
	RUNS="$RUNS england:things england:tour england:drive england:ball england:together england:toys"
	export GODOT LOGS
	echo "$RUNS" | tr ' ' '\n' | xargs -P 4 -I{} bash -c '
		town=${1%%:*}; case=${1##*:}
		"$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path . \
			--script res://tools/check_movement.gd -- --town="$town" --case="$case" \
			>"$LOGS/$town-$case.log" 2>&1' _ {}
	for RUN in $RUNS; do
		LOG="$LOGS/${RUN%%:*}-${RUN##*:}.log"
		if ! grep -q '^MOVEMENT .* fails=0$' "$LOG" || grep -q 'SCRIPT ERROR' "$LOG"; then
			fail "$RUN" "$LOG"
		fi
	done
fi

[ $FAILED -eq 0 ] && echo "CHECK OK"
exit $FAILED
