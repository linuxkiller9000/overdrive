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
