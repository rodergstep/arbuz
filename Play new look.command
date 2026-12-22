#!/bin/bash
# Double-click to play the game. It keeps its own progress, so the real
# game's save is not touched. Anything given on the command line goes to tools/play_new_look.gd.
cd "$(dirname "$0")" || exit 1
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
if [ ! -x "$GODOT" ]; then
	echo "Godot is not in the Applications folder, so the game can't start."
	exit 1
fi
TOWN=ukraine
if [ -t 0 ] && [ $# -eq 0 ]; then
	echo "Tygrytsa's Journey"
	echo
	echo "  1  Ukrainian village (starts by itself in 10 seconds)"
	echo "  2  English town"
	echo
	read -r -t 10 -n 1 -p "Press 1 or 2: " KEY
	echo
	case "$KEY" in 2) TOWN=england ;; esac
fi
echo "Getting ready..."
"$GODOT" --headless --audio-driver Dummy --path . --import --quit >/dev/null 2>&1
echo "The game is opening. Close its window to stop."
# NEW_LOOK_AUDIO=Dummy mutes a test run.
exec "$GODOT" ${NEW_LOOK_AUDIO:+--audio-driver "$NEW_LOOK_AUDIO"} --path . --script res://tools/play_new_look.gd -- --town=$TOWN ${NEW_LOOK_ARGS:-} "$@"
