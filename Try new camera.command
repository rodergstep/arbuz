#!/bin/bash
# Double-click to try the camera that follows behind him (F2 switches it off and on while playing).
# Its own progress, like "Play new look.command"; the real game's save is not touched.
export NEW_LOOK_ARGS="--camera=behind --save=camera_try"
exec "$(dirname "$0")/Play new look.command" "$@"
