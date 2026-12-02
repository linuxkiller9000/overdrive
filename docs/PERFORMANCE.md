# Performance Benchmarks

## Hardware Targets
- **Low:** 30 FPS at 720p on OpenGL 2.1-era GPU (Intel GMA 4500 / GeForce 8600 / Radeon HD 3000 class)
- **Medium:** 60 FPS at 1080p on Intel HD 4000 / GT 640 class
- **High:** 60 FPS at 1080p on GTX 1050 / Ryzen iGPU class

## Phase 0 Measurements
| Preset | Resolution | Machine / Environment | Measured FPS | Status |
| --- | --- | --- | :---: | --- |
| Low | 1280x720 | Mesa llvmpipe (GL 2.1 override, Xvfb) | N/A | `[!]` Blocked — Godot 3.6.3, Xvfb, and Mesa not installed in offline VM |
| Medium | 1920x1080 | Mesa llvmpipe (GL 2.1 override, Xvfb) | N/A | `[!]` Blocked — Godot 3.6.3, Xvfb, and Mesa not installed in offline VM |
| High | 1920x1080 | Mesa llvmpipe (GL 2.1 override, Xvfb) | N/A | `[!]` Blocked — Godot 3.6.3, Xvfb, and Mesa not installed in offline VM |
