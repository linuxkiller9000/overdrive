# Render harness notes

Lessons from the dev render rigs (`dev/track_view.*`, `dev/stat_view.*`, `dev/speed_scan.*`).
None of these files ship; the harnesses themselves are never committed.

## Find the race manager by property, not by name

`get_tree().get_root().find_node("RaceManager", true, false)` returns null in this rig. A block
guarded by `if rm != null` therefore does nothing, silently: the traffic-off pass and a top-speed
raise both ran zero times and printed nothing, which looked exactly like a feature that was on.

Use a walk that returns the first node exposing a non-null `player_car`:

    func _find_rm(n: Node) -> Node:
        if n.get("player_car") != null:
            return n
        for c in n.get_children():
            var r: Node = _find_rm(c)
            if r != null:
                return r
        return null

A fallback that grabs "the first node with `speed_kmh`" is worse than no fallback: that is an AI
car. Holding its velocity while the chase camera follows the player is what produced a "220 km/h"
frame with the camera detached and the wrong car in shot. Prefer a loud `print` on the failure path
over a silent fallback.

## Do not hold speed by writing linear_velocity

Setting `linear_velocity = forward * (kmh / 3.6)` every frame overrides the vehicle's own physics.
The car keeps its heading but loses ground contact and launches off every crest, so a frame that
should be a clean 220 km/h straight shows the car floating above the road. Speed has to come from
the drive, not from the integrator.

Raising `car_data.top_speed_kmh` does not help either: it is only a cap (`vehicle.gd` uses it for
the speed ratio and the nitro ceiling), and the stock AI brakes for corners. Measured ceiling on
desert_canyon_a with the stock drive: frame 240 = 32 km/h, 720 = 93, 900 = 98-100, 1200 = 106,
1800 = 97. A genuine high-speed frame needs a track with a long straight, or a harness that scales
engine force and suppresses AI braking.

## Turning traffic off changes the race line

With every other car hidden and uncollided, the player's early line changes and it can end up stuck
against a barrier at 17 km/h where the same frame with traffic runs at 98. If a frame is being judged
for looks, keep the two builds identical apart from the thing being judged.

## Flag flips consume the shared RNG

The wisp branch draws from the shared `_rng` during track dressing, so switching `_dust_wisps` off
reshuffles later random placement, including the starting grid. Two "same frame" renders can then
show different positions and a 2 km/h speed difference. Say so when sending a comparison pair.

## Parse check before every render

A missing method declaration costs a full render (65 s at frame 240, up to 8 min at frame 1800)
before the error appears. Run a `--check-only` style parse over every touched script first, and check
the exit status, not just the presence of output: a `grep -q` in a pipeline once swallowed a gate
failure and the line was reported as passing.

## Renders are serial

One render at a time, one core. Always `--fixed-fps 60` and `OVERDRIVE_NOANISO=1`. Frame cost grows
with the frame number; frame 900 costs about 4 minutes at 480x270 on llvmpipe.

## Three wrong turns that cost a session (rain, 5 December)

### Rotating the particle node drags the emission box with it

The rain streak has to point along the drop's motion as the camera sees it, which changes every frame.
Rotating the `CPUParticles` node to do that also rotates its emission box, because the box is built in
the node's space. At 93 km/h the apparent velocity is nearly horizontal, so a 12 m tall emission volume
became a horizontal slab and the rain left the frame almost entirely. The fix is to keep the node's
basis at identity and rotate the streak geometry in the material instead (a `ShaderMaterial` with
`axis_x` / `axis_y` / `axis_z` uniforms, applied to `VERTEX` in `vertex()`).

### The density arithmetic is over the real visible volume, not the emission box

A "denser" 10 x 10 x 12 m box near the camera is mostly above and behind the view: the camera looks
down the road, so most of the drops in it are out of frame. The volume that actually has to be full of
drops for rain to read is about 25 m wide, 15 m tall and 40 m deep, roughly 15,000 cubic metres. At 72
drops that is one drop per 200 cubic metres, and no count a phone can afford fills it. The dust sheet
that did read as streaks was at about 0.4 per cubic metre, which would be 6,000 drops here - eighty
times the low budget. Measure density against the visible volume, not the box you authored.

### A radial streak coordinate system is degenerate

Building the streak space from `dir = normalize(pixel_offset)` makes `along = dot(p, dir)` equal to the
radius and `across = dot(p, perp)` equal to zero everywhere. Every pixel lands in the same hashed
column, the dash gate never opens, and the shader draws almost nothing while looking perfectly correct
in code. Streaks that fan with perspective need a vertical base direction leaned by the horizontal
offset (`dir = normalize(vec2(x * lean, -1))`), not a radial one.

## Desktop export (Linux, Windows)

- Export with the x11 binary under xvfb, not the headless server binary:
  `xvfb-run -a ~/tools/Godot_v3.6.3-stable_x11.64 --path . --export "Linux/X11" build/desk/linux/overdrive.x86_64`.
  The linux_server binary hung with no output (5 s CPU in 14 minutes, empty log). The x11 binary finished in under a minute.
- Boot-check the exported binary with `--quit`. Without it, `timeout` kills the process and stdout is lost (full buffering), so the log looks empty.
- A race frame from the exported binary: run it with `res://dev/track_view.tscn -- --track=... --frame=N --out=...` (dev/ is in the pck).
- Updater on desktop works. Patch pak + state.json in the binary's user dir gives:
  `[Updater] mounted patch overdrive-patch-d7fb7f3.pck (v0.7.47-jarama-d7fb7f3, 2226112 bytes)` and `res://data entries=6 ui/screens entries=26`, so base data stays visible under the patch. It does not download by itself: the menu checks, the user taps download, the next launch mounts.
- The Updater reads /releases/latest and wants an overdrive-patch-*.pck asset. Desktop releases must be created with `--latest=false`, and `gh release create --target` needs the full SHA.

## A black slab in the corner is usually a car

Twice on 5 December an unexplained black shape in a rainy frame turned out to be a car: first a
traffic car's roof, then a parked prop from `themed_builder._parked_car()`. Both times the geometry
was deliberate and the near-black paint was the defect, not the renderer. Before chasing a rendering
bug, look for a car: hide traffic, then the parked props, then shadows, and only then start reading
shader code. See the paint floor in `docs/STYLEGUIDE.md`.
