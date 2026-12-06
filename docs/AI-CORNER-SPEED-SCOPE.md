# Corner speed from line curvature (option C)

What it would take. Nothing here is built. The pace numbers quoted come from the
four-seed runs behind `docs/AI-CORNERING-DIAGNOSIS.md`.

## The short answer

Nine harness runs, and most of them are measurement rather than code. Three
files, plus one measured number per car. It makes the cars slower at the apex
and, if it works, faster over a lap, because the time the field loses today is
lost stopped against a barrier rather than in a corner. The part I cannot
promise is that the average-speed figure goes up: on the tracks where the AI
already runs clean it will go down slightly. That trade is the whole decision.

## Where the speed decision happens today

`ai/ai_driver.gd`, `_physics_process`:

- line 25: lookahead `lerp(18, 42, speed/280)`
- line 27-28: target point at that lookahead, far point 35 m beyond it
- line 32: `turn_sharpness = abs((far_pt - target_pt).normalized().dot(basis.x))`
- line 36: `throttle = clamp(skill_speed * (1 - sharpness*0.35), 0.35, 1.0)`
- line 37: brake `0.55` only above 180 km/h and `sharpness > 0.65`
- line 38: handbrake above 130 km/h and `sharpness > 0.55`

The line itself is one function, `RacingLineHelper.get_lookahead_point` in
`ai/racing_line.gd`.

`turn_sharpness` is a good "is it turning" signal and a bad "how tight" signal.
It is the lateral component of a 35 m chord, so a 60 m hairpin and a 200 m
sweeper produce similar numbers. Nothing in the driver knows the radius, so
nothing can know the speed the radius allows. The throttle floor of `0.35` means
it never fully lifts, which is why the trace holds 0.81-0.90 throttle all the way
to the barrier.

## The part that makes this more than a formula

There is no friction circle in this model, so there is no corner speed to read
off a coefficient. `vehicle/vehicle.gd` lines 549-564:

- lateral: `add_central_force(-right * lat_speed * mass * 6.5 * grip_val)`, with
  `grip_val = lateral_grip_curve.interpolate(slip)`. That is a lateral velocity
  damper, not a maximum lateral force.
- yaw: `torque = (yaw_target - yaw_rate) * mass * 3.8`, with
  `yaw_target = -steer * 2.25 * clamp(speed/35, 0, 1)`.

The fastest a car can hold a radius is emergent from a damper, a yaw setpoint and
`top_speed_kmh`. It cannot be computed from the data, only measured. That
measurement is the first slice of C, and it is the honest reason C is not a
one-line change.

## The smallest shippable slice

1. **Measure, do not derive.** A dev script that holds a fixed radius at
   increasing speed and records the speed where sideslip passes about 0.35 or the
   car leaves the radius by 2 m. Three radii per car (30, 60, 150 m), 32 cars
   from `data/cars/*.tres`. The output is one number per car: the held lateral
   acceleration at the limit, `v^2 / R` at that speed, in m/s^2.
2. `resources/CarData.gd`: one export, `corner_accel: float = 12.0`.
3. `ai/racing_line.gd`: add `curvature_at(curve, offset, window_m = 12.0)`, three
   baked samples and the circumscribed radius, returning `1/R`.
4. `ai/ai_driver.gd`: after line 32, sample curvature at the lookahead and set
   `v_cap = sqrt(car_data.corner_accel * R)` clamped to `[45, top_speed*0.97]`.
   Then `throttle_input = min(existing, 1.0 if speed < v_cap else 0.0)` and brake
   when `speed > v_cap * 1.08`. Keep `turn_sharpness` for the handbrake and nitro
   gates; do not replace it.

Cost: about six curvature samples per car per frame, no allocation, three files
and one number in each of 32 car files. No new nodes, no new dependency, GLES2
untouched.

## What it breaks

1. **The neon line is a 12-point polyline.** `neon_district_builder.gd` lines
   69-90 add 12 points with zero handles, so the baked curve is 12 straight
   segments: curvature is 0 along a segment and undefined at a vertex. A radius
   estimate on those 24 files reads as a hairpin every ~190 m. The fixes are
   smoothing the neon `RacingLine` (invisible geometry, but it changes the line
   the AI drives on 8 shapes) or a window wide enough to ignore the vertex, which
   then cannot see a real hairpin. This is the largest unknown in C and it is AI
   behaviour on his neon tracks, so it is his call, not mine.
2. The themed curves are 300 points over ~2,387 m and smooth, so C behaves there
   first. Jarama is 498 points, Spa 901, and both are smooth enough.
3. Pace balance moves on every track. The rubber-band multiplier and
   `skill_speed` will fight the new cap; all of it needs re-measuring on the same
   four seeds.
4. The numbers in `docs/AI-CORNERING-DIAGNOSIS.md` go stale and need a re-run,
   not an edit.
5. Split-screen layout untouched, combat AI untouched, no new dependency.

## Faster or slower, which is the question

Two numbers, and they move in opposite directions:

- **Corner speed goes down**, by design. The AI lifts where it currently holds
  0.81-0.90 throttle into a corner.
- **Lap pace should go up where the AI currently stops.** On desert seed
  20251205 the field spends 118 frames under 8 km/h and touches the barrier 130
  times. A working cap should drive both toward zero.
- **The mean-speed figure is a moving-frame average.** On the two seeds that are
  already clean (777 and 20260101, 0 barrier samples) C will probably lower it by
  a few km/h. On 20251205 it should raise it, because the stopped frames go away.

So the prediction to test before anything ships: barrier samples 130 to near 0 on
seed 20251205, while moving-only mean speed on 777 and 20260101 drops by no more
than about 4 km/h. If the barrier count does not move, C is a loss. If the mean
drops 10 km/h, C is a loss. Both columns, same four seeds, same harness, same
report shape as B and D.

## Estimate, in runs

- 1 run: the radius sweep across all 32 cars, one headless pass warping between
  cases
- 1 run: wiring plus a smoke pass on desert, with frames looked at
- 2-3 runs: tune the cap constant and the brake margin on desert, docks, spa
- 4 runs: four-seed validation with the B/D columns (barrier samples, standstill
  frames, moving-only mean, max speed, top-speed columns kept)
- 1 run: three race-camera renders

Nine runs. The uncertainty is not the compute. It is the neon polyline, and
whether the cap constant lands in one tuning loop or three.

## One sentence for him

It is a day, not a month, and what decides whether it is worth it is a number
nobody has yet: how much of the 83-96 km/h is the field stopped at walls.
