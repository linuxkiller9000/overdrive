#!/bin/bash
# Race-camera still of a track via dev/track_view.tscn.
#   bash tools/render_track.sh TRACK_ID OUT_NAME   -> /tmp/OUT_NAME.png and /downloads/OUT_NAME.png
# --fixed-fps 60 is REQUIRED. Without it physics follows wall-clock time, so a loaded machine
# gives frames with rivals flipped mid-air or the player on the sidewalk. See tools/RENDERING.md.
cd "$(dirname "$0")/.."
G="${GODOT_X11:-$HOME/tools/Godot_v3.6.3-stable_x11.64}"
timeout 2400 xvfb-run -a "$G" --fixed-fps 60 --path . --audio-driver Dummy --resolution 480x270 res://dev/track_view.tscn -- --track=res://data/tracks/$1.tres --out=/tmp/$2 > /tmp/$2.log 2>&1
mkdir -p /downloads && cp /tmp/$2.png /downloads/$2.png
