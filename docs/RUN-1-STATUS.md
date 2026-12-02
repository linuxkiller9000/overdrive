# RUN 1 STATUS - first execution of OVERDRIVE (2026-12-02)

Everything below was measured in a real environment, not read off the source.

## Toolchain (installed, versions verified)
- Godot 3.6.3-stable: editor (x11.64) and server/headless binary. `--version` -> 3.6.3.stable.official.a3378686f
- Export templates 3.6.3.stable installed to ~/.local/share/godot/templates/3.6.3.stable
- GUT 7.4.2 vendored at addons/gut
- Xvfb + Mesa llvmpipe (software GL). Renderer log: `OpenGL ES 2.0 Renderer: llvmpipe (LLVM 15.0.7, 256 bits)`

## What runs
- Project imports; Boot -> MainMenu runs clean (`--auto-smoke-test` exits 0)
- Race.tscn loads: 516 MeshInstances, 8 racers spawned, HUD live, chase camera follows
- GUT: 10 scripts / 20 tests / 72 asserts / 0 failures

## Bugs fixed in this run (all were real, project had never run)
1. post/post.shader sampled `TEXTURE` (the ColorRect's white texture) instead of `SCREEN_TEXTURE`.
   Result before the fix: the whole game rendered as a flat grey gradient. Now the city + LUT grading render.
2. Godot 4 API in a 3.x project: `Basis().looking_at()` (neon_district_builder x2, ai_driver, traffic_manager)
   and `add_central_impulse()` (vehicle.gd x2). Replaced with `Utils.basis_looking_at()` and `apply_impulse()`.
3. Cyclic class_name dependencies: Audio.gd <-> ArcadeVehicle, combat_projectile.gd <-> ArcadeVehicle,
   vehicle.gd and position_tracker.gd referencing their own class names. Edges made untyped/duck-typed.
4. Parse errors: `i % max(1, int(...))` (int % float) in the track builder; `assert_gte` is not a GUT 7 assertion.
5. chase_camera / race_manager calling `update_speed_effects` on a freed post-process node.
6. tools/playtest.gd added: screenshot + scene + FPS harness driven by `--shots=user://dir`.
7. Playtest autoload registered in project.godot.

## Known broken, next run starts here
- Car flips within ~2 s of the countdown; chase camera follows it upside down. Suspect: wheel suspension
  (vehicle/wheel.gd compute_suspension) applying large damper force at wheel offsets, and/or centre of mass.
  The camera code itself is sane (look_at with Vector3.UP).
- Lap counting: LAP 2/3 appears ~2.8 s into the race. race/lap_tracker.gd progress test is wrong.
- 4-5 FPS at 1280x720 on llvmpipe. Software raster, but low; profile lights/particles/shader cost before any FPS claim.
- No export yet, no GL 2.1 override proof, no Wine Windows launch. No repo push. No upgrades.

## How to re-run
    ~/run_od.sh /tmp/out 20 --auto-race-test --shots=user://shots
    ~/tools/Godot_v3.6.3-stable_linux_server.64 --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -ginclude_subdirs -gexit
Screenshots land in ~/.local/share/godot/app_userdata/OVERDRIVE/shots/

## Builds (end of run 1)
- Linux: build/linux/overdrive.x86_64 (34,665,096 B) + overdrive.pck (4,613,312 B)
  packaged: /downloads/OVERDRIVE-run1-linux-x86_64.zip (16,419,587 B)
- Windows: build/windows/OVERDRIVE.exe (36,046,336 B) + OVERDRIVE.pck (4,613,312 B)
  packaged: /downloads/OVERDRIVE-run1-windows-x86_64.zip (16,470,267 B)
- Source snapshot: /downloads/OVERDRIVE-run1-source.zip (2,123,960 B)

Export must use the x11 editor binary under Xvfb:
  DISPLAY=:95 ~/tools/Godot_v3.6.3-stable_x11.64 --path . --export "Linux/X11" build/linux/overdrive.x86_64
The server/headless binary hangs forever on --export (no output, no file); use x11.

## GL 2.1 proof status
- The exported Linux build boots to the main menu and reports
  "OpenGL ES 2.0 Renderer: llvmpipe" and GLCheck VideoDriver=GLES2, GLES2: True.
- MESA_GL_VERSION_OVERRIDE=2.1 with this Mesa 23.2 + Xvfb setup prints
  "X Error: GLXBadFBConfig" before the context comes up. It is non-fatal (the game still
  initialises GLES2), but it is not a clean proof. Next run: either fix the GLX fbconfig
  request (Godot asks for a 3.x fbconfig even under GLES2) or prove the 2.1 floor with
  MESA_GLES_VERSION_OVERRIDE=2.0 plus a real GL 2.1-era check.
- Windows binary was exported but NOT launched: Wine is not installed in this environment.

## Still open (ordered)
1. Lap counting still reports LAP 2/3 seconds after the start even with the grid moved past
   the finish line: curve.get_closest_offset() near the loop seam returns an end-of-curve
   offset, so the wrap test fires. Fix by counting laps on checkpoints, not raw offsets.
2. Player car does not accelerate in the harness because nothing presses the keys; add input
   driving to tools/playtest.gd so screenshots show a moving race.
3. 4-5 FPS on llvmpipe; profile before touching shaders (do not tune against software).
4. Wine for the Windows launch check.
5. Repo push (Stage 2), upgrades (Stage 3).
