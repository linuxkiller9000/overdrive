# Phase 2 Review: Content & Career Foundation vs. Asphalt Legends & Blur

## Top 5 Gaps Found & Fixed in Phase 2
1. **Gap: Single-car vertical slice lacked class progression feel.**
   - *Fix:* Added 6 distinct fictional cars across Classes D–A (`stratos_gt`, `cobalt_zx`, `lynx_coupe`, `mirage_v6`, `talon_r`, `zenith_gt3`), each with custom-proportioned procedural LOD0–LOD2 `.obj` meshes and balanced `CarData` `.tres` curves.
2. **Gap: Metallic-only paint shader lacked Asphalt-style customization depth.**
   - *Fix:* Extended GLES2-safe `shaders/car_paint_gles2.shader` to support Metallic, Matte, Chrome, and iridescent Fresnel Pearl finishes plus 3 procedural decal patterns (`Dual Stripe`, `Cyber Chevron`, `Apex Side`), persisted per-car in `Save.gd` v3.
3. **Gap: Wet weather lacked visual atmosphere on GLES2.**
   - *Fix:* Built `tracks/rainy_downtown/RainyDowntown.tscn` with `CPUParticles` rainfall and GLSL 1.20 `shaders/rain_drops_gles2.shader` screen-space rain droplets.
4. **Gap: No visible feedback on upgrade rank gains before spending credits.**
   - *Fix:* Built `ui/components/StatBar.gd` with animated fill + translucent ghost preview bar and live effective rank counter in `ui/screens/Upgrades.tscn`.
5. **Gap: Career button was locked from Phase 1.**
   - *Fix:* Unlocked `CareerButton` in `MainMenu.tscn` and wired the 4-chapter horizontal `CareerMap.tscn` with star gates, rank recommendations, and blueprint progression.
