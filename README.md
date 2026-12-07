# OVERDRIVE

An arcade combat racer built in **Godot 3.6.3 (GLES2 / OpenGL 2.1)** inspired by Asphalt Legends and Blur, licensed under **GPL-2.0**.

## Features
- **32 Fictional Cars** across Classes D, C, B, A, and S with stage upgrades, blueprint unlocks, and GLES2 Metallic/Matte/Chrome/Pearl + decal customization.
- **6 Environments (24 Routes):** Neon District, Rainy Downtown, Coastal Sunset, Desert Canyon, Snowy Pass, and Industrial Docks.
- **Asphalt-Style Arcade Physics:** 4-raycast suspension, assisted drifting, 3-tier Nitro (Normal / Perfect / Shockwave), stunts (Barrel Roll, 360 Flat Spin, Big Air), and shallow-angle wall glances.
- **Blur-Style Combat:** 8 original power-ups, 3 carry slots, directional threat warnings, smart combat AI, Fans challenges, 1v1 Rival duels, and 6+ modes plus offline Daily/Weekly rotation.
- **Full Feature Set:** 2–4 player local split-screen with quality scaling, per-device input rebinding, ring-buffer replay, photo mode, colorblind/reduced-motion accessibility, and city traffic.
- **OpenGL 2.1 First:** Built and tuned on GLES2 with an optional GLES3 Enhanced mode (`--video-driver GLES3`).

## Known issues

**AI rivals cannot avoid barriers.** The AI brake only fires above 180 km/h, and only the fastest class reaches that speed on some seeds. The throttle reduction clamps at 0.35, so at maximum cornering sharpness throttle still sits at 0.53 to 0.68 and the car never lifts off. Steering saturates at about 40 degrees of error. A rival therefore holds whatever line it arrived on, finds the wall, and is teleported back to the centreline about 10 m sideways. This affects the AI rivals only, not the player's car.

Two candidate fixes were built and measured over four seeds each, and both made it worse. Letting the throttle reach a real floor produced barrier contacts on two seeds that had none before. Reversing and respawning cost 78 extra barrier contacts and left the sideways pop the same size.

The real fix is corner speed derived from the curvature of the racing line. It is scoped, not implemented: [docs/AI-CORNER-SPEED-SCOPE.md](docs/AI-CORNER-SPEED-SCOPE.md). Whether it gets built is the owner's decision.
