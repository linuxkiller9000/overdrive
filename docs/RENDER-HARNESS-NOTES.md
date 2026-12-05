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
