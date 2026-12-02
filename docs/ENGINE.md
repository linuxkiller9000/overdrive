# Engine Decision: Godot 3.6.3 (GLES2 / OpenGL 2.1)

## Decision
OVERDRIVE is built on **[Godot Engine 3.6.3-stable](https://godotengine.org/download/archive/3.6.3-stable/)** using the **GLES2** renderer (`rendering/quality/driver/driver_name = "GLES2"`, `fallback_to_gles2 = true`) and statically-typed GDScript.

## Why Godot 3.6.3 Instead of Godot 4
- **Hard OpenGL 2.1 baseline:** Godot 4's Compatibility renderer requires OpenGL 3.3 / OpenGL ES 3.0. Legacy GPUs (Intel GMA 4500, GeForce 8600, Radeon HD 3000 class) only support OpenGL 2.1.
- **Native GLES2 support:** Godot 3.6.3 maps GLES2 directly to OpenGL 2.1 on desktop Linux and Windows, while still providing 3D physics interpolation (`physics/common/physics_interpolation = true`), 120 Hz fixed physics stepping, Rooms & Portals occlusion culling, and S3TC VRAM compression.

## GLES2 Limits & Visual Playbook
Because GLES2 uses GLSL 1.20 and single-pass-per-light forward rendering, the following rules are enforced across every phase:

1. **Forbidden in baseline:** GPU `Particles`, `GIProbe`, SSR, SSAO, HDR-only effects, auto exposure, built-in tonemapping, clearcoat/anisotropy/SSS/refraction material features, `textureSize()` without uniform workarounds, and GL 3+ GDNative calls.
2. **Lighting:** Bake all static geometry and neon signage with `BakedLightmap`. Cap real-time lights to at most 1 shadowed `DirectionalLight` plus minimal local player lights.
3. **Fake HDR & Post-Process:** Render 3D world into a `Viewport`, then apply a GLSL 1.20 full-screen post shader for filmic tonemapping, 2D LUT color grading, vignette, chromatic aberration, grain, radial speed blur, and nitro distortion. Use built-in GLES2 glow for bloom.
4. **Reflections & Car Paint:** `ReflectionProbe` (update Once) / baked cubemaps for car paint and wet roads (planar reflection `Viewport` on High only). Custom GLES2 car paint shader with metallic flake normal noise and fake clearcoat (second specular lobe + Fresnel cubemap).
5. **UI Glass Blur:** Downsampled `Viewport` + 2-pass separable blur shader (no `SCREEN_TEXTURE` mipmaps on GLES2).
6. **VFX & Skid Marks:** Pooled `CPUParticles` only, capped per quality preset; dynamic ring-buffer `ArrayMesh`/`ImmediateGeometry` for skid marks.
7. **Startup Guard:** `autoload/GLCheck.gd` logs `OS.get_current_video_driver() == OS.VIDEO_DRIVER_GLES2` and displays an error dialog if the detected OpenGL version is below 2.1.
