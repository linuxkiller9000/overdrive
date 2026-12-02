# OVERDRIVE upgrade plan (proposal, not started)

Order follows what the player sees first. Sizes are shape, not dates:
S = a day-ish of work inside one or two files, M = a few files plus new assets,
L = a system that touches several screens and needs its own test pass.

Frame budget status first, because it gates everything below.

## Frame budget: never measured on real hardware

- `docs/PERFORMANCE.md` has no measurement for any preset: every row is `[!]` blocked.
- The only numbers that exist are from my own runs on Mesa **llvmpipe** (software
  rasteriser, CPU-only): 4-5 FPS at 1280x720 in a race. That says nothing about a
  real GPU and must not be used to size anything.
- Structural facts I can see in the scene without a GPU: the Neon District scene
  instantiates **516 separate MeshInstance nodes**, one `SpatialMaterial` per building,
  no instancing, no LOD chain on buildings, no baked lightmaps, no omni/spot lights
  (so no per-light passes), one full-screen post pass with 6 texture taps, and
  CPUParticles capped by preset.
- Consequence: the plan below assumes we have headroom on real hardware but does not
  spend it blindly. Every visual item that adds cost says what it adds, and the first
  thing to do when he runs the build is capture his FPS with the F3 overlay and a
  preset sweep, so the rest is sized against a real number.

## 1. Cars and city look (what he sees in the first five seconds)

1. **Car silhouettes.** The hero car is a 928-vertex procedural OBJ shaped like a dome
   with cylinder wheels (`vehicle/meshes/vortex_rs_lod0.obj`, `_wheel.obj`). Replace with
   a real low-poly car body: separate body, glass, wheels, calipers, lights, ~8-15k tris,
   built as a Blender-sourced OBJ or generated from a profile curve in GDScript.
   Code: `vehicle/meshes/`, `vehicle/Vehicle.tscn` (wheel offsets are already correct).
   Size: **M** (asset work, no systems).
2. **Car paint and lights.** `shaders/car_paint_gles2.shader` already does flakes and a
   fake clearcoat, but it is applied to a dome. Add emissive headlight and brake-light
   materials driven by input (`vehicle/vehicle.gd` already knows brake/throttle state).
   Size: **S**.
3. **City that reads as a city.** Every building is one box with one flat colour
   (`tracks/neon_district/neon_district_builder.gd`, `_add_box_static`). Add: emissive
   sign quads with a neon shader, window grids as a texture on the building material,
   rooftop silhouettes, and 2-3 landmark set pieces at the main viewpoints. Buildings
   become MultiMesh or a merged mesh per block so the node count stops being 516.
   Size: **M** for signs and windows, **L** for the MultiMesh/merge pass.
4. **Ground and sky.** The road is a dark noise texture with no wet look and the sky is
   a flat gradient. Add a wet-asphalt roughness mask plus a ReflectionProbe, a proper
   sky gradient with horizon glow, and fog tuned to the palette.
   Code: `tracks/neon_district/*`, `tracks/materials/`. Size: **M**.
5. **Lighting pass.** No lights exist on the track today. Bake the emissive signs into
   a BakedLightmap and add at most one shadowed directional light, so the scene has
   shape instead of flat colours. Size: **M**, and it is the item most likely to cost
   frame time, so it comes after the FPS sweep.

## 2. Speed and drift feel

6. **Camera speed language.** `camera/chase_camera.gd` already lerps FOV 70 -> 92 and has
   a nitro kick, but the effect is invisible because nothing else moves. Add: shake on
   kerbs and impacts (exists, unused), a slight camera pull-back under acceleration, and
   a horizon tilt tied to drift angle. Size: **S**.
7. **Speed lines and blur.** `post/post.shader` has a 6-tap radial blur driven by
   `radial_blur_strength`, but `PostProcessStack.update_speed_effects` is only fed when
   the player is above 55% speed and only on Medium+. Wire it to speed always on High,
   add a cheap screen-space speed-line overlay, and make nitro add the distortion that
   is already in the shader. Size: **S**.
8. **Drift that pays.** `vehicle/drift.gd` computes a drift angle and `vehicle.gd` adds
   nitro from it, but there is no smoke, no skid audio, no drift score, and no exit
   boost. Add CPUParticles smoke at the rear wheels, tyre screech by slip, a drift
   chain multiplier on the HUD, and a small speed boost on a clean exit. Size: **M**.
9. **Handling tuning pass.** The suspension now has a clamped damper (my fix), which is
   stable but soft. Retune spring/damper, grip curve and steering authority against a
   measured lap time, not by feel alone. Size: **M**, and it needs him driving.

## 3. Feedback for nitro, takedowns, stunts

10. **Nitro.** The bar fills and `vehicle/nitro.gd` has Perfect and Shockwave states, but
    nothing tells the player. Add: a HUD flash on the Perfect window, a shockwave camera
    punch, a colour shift on the exhaust particles, and an audio whoosh per tier.
    Size: **S**.
11. **Takedowns and stunts.** `camera/takedown_cam.gd` and `vehicle/stunt_detector.gd`
    exist and fire signals; the HUD has `StuntPopup`. Make them land: slow-mo on
    takedown, a popup with the stunt name and nitro gained, and a combo counter.
    Size: **S**.
12. **Impact feel.** Hit-stop exists (`ChaseCamera.trigger_hit_stop`) but is only wired to
    takedowns. Add it to wall glances and hard landings, plus rumble. Size: **S**.

## 4. Menus and career

13. **Main menu.** `ui/screens/MainMenu.tscn` is plain buttons over a 3D turntable. Build
    the slanted tile layout from the spec, with the focus glow and the staggered entry
    animation, and a real title treatment. Size: **M**.
14. **HUD restyle.** `ui/hud/RaceHUD.tscn` is functional but generic: a thin speed bar and
    a small nitro strip. Rebuild as an Asphalt-style cluster (big speed number, gear,
    nitro arc with the Perfect window marked, position badge). Size: **M**.
15. **Career and results.** `ui/screens/CareerMap.tscn` is a list; `Results.tscn` counts
    up credits. Give the career map chapter cards with stars and lock states, and give
    results a podium, car art and a rewards sequence. Size: **M** each.
16. **Loading screen.** Add car art and a tip line (`ui/screens/LoadingScreen.tscn`).
    Size: **S**.


## Multiplayer: full garage for everyone (his requirement)

In multiplayer every car is unlocked and free for every player. No purchases, no
blueprint unlocks, no progression gate, no rank requirement. Single-player career keeps
its progression; multiplayer ignores it.

Where this lands in the code:
- `net/network_manager.gd` + `ui/screens/MultiplayerLobby.tscn`: the lobby builds its car
  list from all 32 `data/cars/*.tres` instead of the unlocked subset, and the selected car
  is sent to the server as part of the player state.
- `autoload/Progression.gd`: add an explicit "unlock checks do not apply in multiplayer"
  path rather than special-casing it at each call site, so career and multiplayer cannot
  drift apart.
- `autoload/Save.gd`: nothing changes; multiplayer must not write unlocks.
- Guard: a test that the multiplayer car list size equals the total car count, so a later
  content pack cannot quietly re-gate it.

Size: **S** for the lobby and the progression switch, **S** for the test.

## What I would not do yet

- No GLES3 "Enhanced" mode, no GPU particles, no SSR/SSAO: the floor is OpenGL 2.1 and
  everything above must hold on GLES2 first.
- No new content (cars, tracks, modes) until the look and feel of the first track are
  right. Content multiplies whatever the current quality level is.
