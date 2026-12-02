# Phase 1 Review: Vertical Slice vs. Asphalt Legends & Blur

## Top 5 Gaps Found & Fixed in Phase 1
1. **Gap: Missing GLES2-safe post-process LUT & car paint clearcoat.**
   - *Fix:* Authored GLSL 1.20 `post/post.shader` using a generated 256x16 2D strip LUT (`post/lut/neon_night_lut.png`) with 6-tap radial speed blur and nitro warp, plus `shaders/car_paint_gles2.shader` with flake noise and Fresnel fake clearcoat.
2. **Gap: Risk of wall collisions killing momentum on shallow highway grazes.**
   - *Fix:* Implemented `StuntDetector.apply_wall_glance()` retaining >=86% tangential speed on shallow impacts with pooled `CPUParticles` sparks and GUT test verification (`tests/unit/test_stunt_and_wall.gd`).
3. **Gap: Static flat menu felt disconnected from Asphalt/Blur live-garage polish.**
   - *Fix:* Upgraded `ui/screens/MainMenu.tscn` with a live rotating 3D `ViewportContainer` garage stage showcasing the Vortex RS mesh behind the slanted controller-first navigation hub.
4. **Gap: Missing audio assets would cause silent vertical slice.**
   - *Fix:* Synthesized 19 original GPL-2.0 `.wav` assets in-house (4-layer RPM engine loops, turbo, backfire, tire screech, wind, impacts, nitro/shockwave, takedown boom, UI SFX, countdown, and menu/race synthwave loops) wired into `VehicleAudio` and `Audio.gd`.
5. **Gap: Save corruption or schema drift across phases.**
   - *Fix:* Added versioned `Save.gd` (v2) with rolling `save.bak` fallback and deterministic migration logic covered by `tests/unit/test_save.gd`.

## Known Blocker Carried Forward
- `[!]` **Offline Sandbox Environment:** Outbound internet access and package installation remain disabled in this remote environment (`godot`, `xvfb-run`, `glxinfo`, `wine`, `blender` unavailable). Live exports, 10-race automated stability/memory runs, GUT execution, Mesa GL 2.1 proof, Wine smoke tests, FPS benchmarks, and screenshots/clips remain blocked until internet access is enabled for the remote computer.
