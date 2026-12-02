# Phase 4 Review: Full Feature Set vs. Asphalt Legends & Blur

## Top 5 Gaps Found & Fixed in Phase 4
1. **Gap: Split-screen rendering 2–4 viewports on GLES2 can overwhelm old GPUs.**
   - *Fix:* Implemented `SplitScreenManager.compute_scaled_preset()` automatically stepping down 1 quality tier for 2P and 2 tiers for 3–4P while sharing a single 3D `World`.
2. **Gap: Replays can leak memory on long races.**
   - *Fix:* Built `race/replay_recorder.gd` as a fixed 3,600-frame ring buffer verified in `tests/unit/test_phase4_features.gd`.
3. **Gap: Missing accessibility support for colorblind and motion-sensitive players.**
   - *Fix:* Added GLES2-safe `shaders/colorblind_gles2.shader` (Protanopia, Deuteranopia, Tritanopia), `reduced_motion`, `hud_scale`, and `ui/hud/subtitle_bar.gd` persisted in `Settings.gd`.
4. **Gap: Controller-first prompts must reflect actual player hardware.**
   - *Fix:* Added `ui/components/ButtonPrompt.gd` auto-switching keyboard vs. gamepad glyphs plus per-device rebinding in `ui/screens/InputRebind.tscn`.
5. **Gap: City tracks felt empty without ambient traffic risk/reward.**
   - *Fix:* Built `ai/traffic_manager.gd` with pooled lane cruisers and a `NEAR MISS` nitro reward trigger at 140+ km/h.
