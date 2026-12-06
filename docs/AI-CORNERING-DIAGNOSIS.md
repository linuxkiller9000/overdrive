# AI cornering diagnosis

Written Sunday 6 December 2026 against `car-provenance` HEAD 136a742.
Diagnosis only. Nothing in `ai/` was changed to produce this, and nothing here is a recommendation.
AI behaviour is the owner's call; this page exists so he can see the mechanism and decide.

## The mechanism in one line

The AI has a brake it can never reach, a throttle it can only cut by about a third, and steering that
saturates at a 40 degree error, so it corners by holding whatever line it arrived on, and when that
line runs out it drives into the barrier and waits for the anti-stuck respawn to rescue it.

## The constants, and where they are set

All from `ai/ai_driver.gd`, `_physics_process`.

| what | line | code | effect |
| --- | --- | --- | --- |
| lookahead | 25 | `lerp(18.0, 42.0, clamp(speed_kmh / 280.0, 0.0, 1.0))` | 18 m at rest, 24.9 m at 80 km/h, 42 m only at 280 km/h |
| steering | 31 | `clamp(atan2(local_target.x, -local_target.z) * 1.45, -1.0, 1.0)` | full lock from a 39.5 degree error upward; no proportional response past that |
| sharpness | 32 | `abs((far_pt - target_pt).normalized().dot(basis.x))` | how far the chord 35 m beyond the target leans off the car's own heading. It is not the curvature of the racing line |
| throttle | 33 | `clamp(skill_speed * (1.0 - turn_sharpness * 0.35), 0.35, 1.0)` | see below: the 0.35 floor can never be reached |
| brake | 37 | `0.55 if (turn_sharpness > 0.65 and speed_kmh > 180.0) else 0.0` | needs a corner AND 180 km/h |
| handbrake | 38 | `(turn_sharpness > 0.55 and speed_kmh > 130.0)` | only the fastest cars ever get it |

`skill_speed = (0.86 + skill_level * 0.07) * rubberband`, so 0.86 to 1.00 before rubberbanding
(0.95 to 1.05), i.e. 0.82 to 1.05.

**The throttle floor is dead code in practice.** With `skill_speed` at 0.93 and `turn_sharpness` at
its maximum of 1.0, throttle is 0.93 * 0.65 = 0.60. The clamp to 0.35 never binds. The sharpest
corner the AI can see still gets 53 to 68 percent throttle, depending on skill and rubberband. It lifts a third, it never lifts off.

**The brake condition needs 180 km/h, and most of the field never reaches it.** The themed loop
tops out around 146 km/h, and the P72 peaks at 172.4 on the docks. The fastest car does cross it on
some seeds: 214.7 and 234.5 km/h were measured on desert at seeds 20260101 and 424242. So the brake
is not dead code, it is a branch only the fastest car in the fastest class can reach, and only while
it is also in a sharp corner. For the other six rivals it never fires, and on the seed this diagnosis
was traced on it never fired for anyone.

**Steering saturates early and stays there.** `atan2` times 1.45 reaches 1.0 at 0.69 rad, which is
39.5 degrees. Once the target is more than 40 degrees off the nose, more error produces no more lock
and there is no other correction: no throttle cut tied to the error, no brake, no lift.

The three together are the whole cornering model: aim 18 to 42 m up the line, turn toward it, and
keep 53 percent or more throttle whatever happens.

## The trace: 95 km/h to pinned in a barrier in fifteen frames

Desert canyon, seed 20251205, rival `@Vehicle@257` (the E30), 60 fps fixed, simulation only.
`[trace]` output from `dev/track_view.gd`; `lat` is distance from the centreline, `fwd` is what the
car's nose ray hit within 4 m.

| frame | km/h | steer | throttle | yaw rate | wheels down | lat (m) | nose hit |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 745 | 95.4 | -0.38 | 0.86 | 0.06 | 4 | - | - |
| 750-775 | 71.8 to 66.4 | -0.40 | 0.85 | 0.06 | 0 | - | airborne (a jump) |
| 780 | 65.7 | -0.37 | 0.84 | 0.10 | 4 | - | landed |
| 800 | 69.1 | -0.43 | 0.86 | 0.73 | 4 | - | - |
| 830 | 75.3 | -0.90 | 0.90 | 0.57 | 4 | 7.0 | - |
| 840 | 78.6 | -1.00 | 0.87 | 0.62 | 4 | - | - |
| 850 | 79.5 | -1.00 | 0.84 | 0.94 | 4 | 9.3 | - |
| 855 | 80.3 | -1.00 | 0.81 | 0.82 | 4 | - | - |
| 860 | 56.6 | -1.00 | 0.81 | 2.19 | 4 | - | TrackCollision at 3.3 m |
| 865 | 35.0 | -1.00 | 0.83 | 0.80 | 3 | - | TrackCollision at 3.2 m |
| 870 | 5.9 | -1.00 | 0.83 | 2.23 | 3 | 10.9 | TrackCollision at 3.4 m |
| 880 | 3.4 | -1.00 | 0.75 | 1.29 | 4 | - | TrackCollision at 3.0 m |
| 1040 | 0.3 | -1.00 | 0.63 | 0.13 | 4 | - | TrackCollision |
| 1050 | 0.0 | - | 0.87 | 0.00 | 0 | - | respawned to y 1.10 |
| 1080 | 2.9 | - | 0.87 | 0.08 | 4 | - | driving again |

Read the throttle column: 0.81 to 0.90 from 65 km/h to the impact. It never lifts off, and it is
still at 64 percent while pinned. This car never reaches the brake threshold, so on this run there
was no brake input available to it at all. Steering is at full lock from f840, twenty frames before the hit.

The other six rivals on the same corner in the same run stay between 0.5 m and 6.5 m off the
centreline. The E30 is the only car in the run that ever has a barrier within 4 m of its nose:
37 samples against 0 for the other six.

## After the hit: it does not recover, it is recovered

Once pinned, the car sits at 0.3 km/h with four wheels grounded and level, creeping 0.8 m over 140
frames at 64 percent throttle. There is no reverse anywhere in the AI, so throttle cannot free it.

The only thing that ends it is the anti-stuck timer in `ai_driver.gd`: below 8 km/h for 3 s, then
`respawn_at()` puts the car on the nearest centreline point 5 m ahead. On this hit that is a 10.3 m
sideways teleport (x 3.0 to x -7.7) and a 0.72 m lift, in one frame, in front of the camera. The car
then drives off normally.

So the sequence a player sees is: rival misses a corner, buries itself in the barrier, sits there for
three seconds, pops sideways, rejoins. The 14 percent standstill figure measured earlier is this
cycle, repeated.

## Why this car: a hypothesis, not a finding

The E30 is the narrowest-tracked car in the game: 1.334 m between wheel centres, against a field
median of 1.672 m, 20 percent under, and the narrowest of all 46. Its height over width is 0.72
against a median of 0.54.

The argument for it mattering: lateral grip and yaw torque are applied as forces proportional to
mass (`add_central_force(-right * lat_speed * mass * 6.5 * grip_val)` and
`add_torque(basis.y * (yaw_target - angular_velocity.y) * mass * 3.8)`), so both are identical per
kilogram for every car. The grip curves are the same shape in every car file. What is left that
differs per car is where the suspension force is applied, i.e. the wheel offsets, and the E30 has the
narrowest of those in the field.

That is a good argument, not a proof. The test that would settle it is widening `wheel_x_f` and
`wheel_x_r` on a scratch copy of `e30.tres` and re-running the same seed. That edits car data, so it
waits for the owner.

## It is not only the E30

Same measurement on industrial_docks_a, seed 777: the E30 is the fastest rival there (mean 88.0
km/h, max 105.1, zero standstill samples) and three other cars stop instead: g_class_w263 (10
samples), canyon_75_taxi (25) and fairheaven_sw (13). Two runs of that seed are byte-identical, so
the stopping is not noise.

Stopping is per corner per car, which is what a cornering model that cannot brake predicts: whichever
car is narrow, tall or slow enough to lose the line at that particular corner is the one that ends up
in the scenery.

## Options, costed

No recommendation. These are the routes that exist and what each one costs.

**A. Make the brake reachable.** Change the 180 km/h constant to something the cars actually reach,
or make it relative to the car's own top speed. One line. Cost: the brake then fires in corners on
every track for every car, so the whole pace table moves and every balance number measured so far has
to be re-measured. The 83 to 96 km/h field average falls further, and it is already the complaint
against a car built for 240.

**B. Make the lift real.** Raise the throttle reduction from 0.35 to something that can reach the
floor, for example `1.0 - turn_sharpness * 0.65`. One line. Cost: same global pace change as A, and
it makes the slow cars slower, which widens the gap between the field and the player's car.

**C. Drive corner speed from the line instead of the heading.** Replace the chord-dot proxy with a
curvature estimate over the lookahead and compute a maximum corner speed from the grip curve. A small
function in `racing_line.gd` plus a lookup in `ai_driver.gd`. Cost: the largest change of the four,
the one most likely to actually produce braking into corners and acceleration out of them, and the one
most likely to need per-class tuning because the classes differ by 3.1 to 20.7 N per kg of
power-to-weight.

**D. Fix the recovery instead of the cause.** Give the anti-stuck respawn a reverse-and-steer attempt
before it teleports, or place it behind the car rather than 5 m ahead on the centreline. Cost:
localised, touches no pace numbers at all, and removes the visible sideways pop. It does not stop the
car hitting the barrier every lap, it only shortens the time it spends in it.

**E. Leave it.** The field is slow but the races complete, and nothing in this page says the AI
cannot finish a lap.

## What would show whether any of them worked

The measurement that separates them is standstill samples per car per track (`[rcar] zero` in
`dev/track_view.gd`) plus the field mean and maximum. Both are cheap: 45 s per track, no rendering,
reproducible frame for frame on a fixed seed. The barrier count per car (`[trace] fwd`) is the direct
check on whether the car still finds the scenery.
