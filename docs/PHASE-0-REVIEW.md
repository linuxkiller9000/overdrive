# Phase 0 Review: Comparison vs. Asphalt Legends & Blur

## Scope
Phase 0 covers project foundation, engine/GLES2 architecture, boot-to-menu shell, style guide, dependency decisions, and automated build/test pipelines.

## Top 5 Gaps Found & Fixed in Phase 0
1. **Gap: Unverified OpenGL 2.1 runtime fallback risk.**
   - *Fix:* Implemented `autoload/GLCheck.gd` with explicit `OS.get_current_video_driver() == OS.VIDEO_DRIVER_GLES2` logging, `parse_gl_version()` / `is_gl_version_supported()` logic, and a user-facing `AcceptDialog` error for GPUs below OpenGL 2.1, covered by GUT unit tests (`tests/unit/test_gl_check.gd`).
2. **Gap: Missing controller-first focus & safe-area discipline in initial menu shell.**
   - *Fix:* Built `ui/screens/MainMenu.tscn` with a strict 5% (`96x54`) `MarginContainer` safe area, `#0A0F1E` / `#00E5FF` / `#FF2E88` palette tokens, and automatic initial button focus (`quit_button.grab_focus()`).
3. **Gap: Lack of automated smoke-test exit hook for headless GL 2.1 verification.**
   - *Fix:* Added `--auto-smoke-test` CLI flag handling in `autoload/Game.gd`, `Boot.gd`, and `MainMenu.gd` so `tools/run_gl21.sh` can boot through the splash screen to the main menu, verify GLES2 logs with zero shader/GL errors, and exit cleanly with code 0.
4. **Gap: Unpinned toolchain versions risking Godot 3.6.x / GUT version drift.**
   - *Fix:* Pinned `Godot 3.6.3-stable` and `GUT 7.4.2` in `tools/VERSIONS.md` and wrote `tools/setup_env.sh` with automated `SHA512-SUMS.txt` verification.
5. **Gap: Missing export presets for Linux and Windows x86_64.**
   - *Fix:* Authored `export_presets.cfg` with S3TC texture compression enabled and `tests/*,docs/*,tools/*` excluded from game PCKs, wired directly into `tools/build_all.sh`.

## Known Blocker Carried Forward
- `[!]` **Offline Sandbox Environment:** Outbound internet access and package installation are disabled in this sandbox VM, and Godot 3.6.3, Xvfb, Mesa, Wine, and Blender are not pre-installed. Live binary exports, GUT execution, GL 2.1 Mesa proof, Wine smoke test, FPS measurements, and engine screenshots require enabling internet access for the remote computer so `tools/setup_env.sh`, `tools/test_all.sh`, `tools/build_all.sh`, and `tools/run_gl21.sh` can run.
