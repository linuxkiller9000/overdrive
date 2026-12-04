# Rendering and AI-drive tests: ALWAYS use --fixed-fps 60

Godot's physics advances by real elapsed time unless `--fixed-fps` is given. Any headless
script that steps frames (renders, tools/ai_drive_test.gd) then depends on CPU load:
- race stills show rivals flipped mid-air or the player car on the sidewalk,
- AI-drive distances swing (same code gave 388/407/388/870/401 and 332/356/196/938/471).

Rules:
1. Race stills: `bash tools/render_track.sh TRACK_ID OUT_NAME` (adds the flag for you).
2. AI drive: `godot --fixed-fps 60 --path . -s tools/ai_drive_test.gd -- --trk=ID --frames=1600`.
   Reference for rainy_downtown_a at fixed 60: 388 407 388 870 401.
3. Never quote distances or judge a frame from a run without the flag.
4. Never claim FPS from llvmpipe (draw calls, vertices, vram are valid).
