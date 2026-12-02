# Phase 3 Review: Combat & Modes vs. Blur & Asphalt Legends

## Top 5 Gaps Found & Fixed in Phase 3
1. **Gap: Power-ups needed original visual identity and audio feedback without external IP.**
   - *Fix:* Built 8 original power-ups (`Tri-Seeker`, `Pulse Bolts`, `Nova Pulse`, `Apex Surge`, `Arc Mine`, `Aegis Field`, `Nano Repair`, `Hyper Surge`) with procedural 64x64 neon icons (`ui/hud/icons/pu_*.png`), synthesized `.wav` firing SFX, and GLES2 `CPUParticles` projectiles.
2. **Gap: Combat racing feels unfair without defensive awareness.**
   - *Fix:* Implemented `combat/threat_warning.gd` computing incoming direction (`REAR`/`LEFT`/`RIGHT`) and distance with an audible warning alarm (`audio/sfx/threat_warn.wav`), plus `Aegis Field` shield absorption in `PowerUpInventory`.
3. **Gap: AI racers firing blindly breaks Blur-style tactical combat.**
   - *Fix:* Added `_evaluate_combat_ai()` in `ai/ai_driver.gd` so AI uses `shield`/`repair` defensively when damaged, drops `mine` backward, and fires offensive power-ups forward.
4. **Gap: Single Classic mode lacked replayability.**
   - *Fix:* Implemented `race/mode_rules.gd` covering Combat, Elimination, Knockdown, Infected, Time Attack, Gate Drift, and 1v1 Rival duels (`data/rivals/*.tres`), plus `race/fan_challenges.gd` for in-race Fan objectives.
5. **Gap: Live-service daily/weekly events normally break offline.**
   - *Fix:* Added deterministic date-seeded `autoload/OfflineEvents.gd` that rotates daily and weekly events offline with zero server dependency.
