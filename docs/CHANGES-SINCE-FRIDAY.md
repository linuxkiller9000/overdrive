# What changed since Friday

One page, in terms of what you would notice playing, not in terms of commits. Written against
`integration` at e80e5ef, which is the single branch everything proven now sits on.

Each section says whether it is **proven** (seen working, measured, or looked at on screen),
**in the tree but unheard or unseen**, or **proposed** and waiting for you.

## The wet road

**Proven, in the tree.** 7f7ec76, 03bd078, 4fb33e4.

Rainy Downtown and the docks had rain falling on dry-looking asphalt. The road is now a soaked
surface: roughness 0.35 to 0.12 and specular 0.35 to 0.85, so the lamp masts and the sky smear along
the road instead of sitting on a matte slab, with the albedo tinted down about a third and cooled.
Standing water is twice as common and some of it now sits in the wheel tracks where the car drives
rather than only at the kerb. Puddles are glossier (roughness 0.06) and read brighter at the centre.

Cost: no new shader, no new material, no extra draw call, nothing added to the per-frame path. About
24 more puddle sites on the loop, roughly 480 more triangles inside a mesh that already existed.

Also fixed in the same pass, because it was in the frame: the rain was drawing as full-height white
bars across the screen. The emitter sat on the camera, so drops spawned as close as 0.3 m from the
lens, and a 1.4 m streak at that range fills the frame vertically. It now sits 15 m ahead of the
camera, so the nearest drop is about 9 m away and reads as a streak. Same fix on the docks. The cost
is one vector add per frame on a transform that was already being written.

## Rain: it looks like rain now

**Proven.** 4bcf59f and earlier.

The track was called Rainy Downtown and nothing fell on it. Now: streaks that lean with the car's
speed, and a street that reads as a city rather than a road in a void. Two things were wrong
underneath and are fixed: the rain was drawn from an emission box that rotated with the streak
direction, so at 93 km/h the box turned into a horizontal slab and the rain left the frame; and the
density was counted over the emission box instead of the volume you can see, which is why earlier
attempts looked like dust.

Parked cars are placed every 24 to 46 m, never in corners, and their paint is lifted off near-black
so they read as cars in the rain.

## Tyre marks and smoke

**Proven.** 07a1da8, 29109e3, 9368cb7.

Each grounded rear wheel lays its own soft-edged ribbon where the tyre meets the road, in 0.45 m
segments grouped into 36-segment chunks, and only the chunk being filled is rebuilt. Colour and
opacity change per surface: dark wet tarmac on rainy and docks, light grey-blue ruts with white spray
on snow, warm tan scuffs on desert. Smoke trails behind the car in world space instead of hugging the
bumper.

Cost is bounded on purpose: a pool of 24 chunks for the whole scene, oldest recycled, so at most 24
extra draw calls and about 10,400 vertices however many cars slide. Smoke is capped scene-wide at 2, 3
or 4 sliding cars depending on tier, worst case 160 live puffs at the low tier.

## Black is a colour, not a hole

**Proven.** d52c4dc.

Two "black slab in the corner" investigations in one night both turned out to be cars: a traffic car's
roof, then a parked prop. The paint was so dark that under overcast lighting it stopped reading as an
object. Fixed for the parked cars, and the rule is now in the style guide: the darkest body value on
any car is 0.22, because below about 0.10 a car becomes a hole in the frame.

## Docks, coastal, snowy, desert

**Proven.** Earlier passes, unchanged since.

- **Docks**: a real harbour yard, apron, container stacks, gantry cranes, warehouse sign band, drums
  and yard lines, with damp patches instead of blown white blobs.
- **Coastal**: sun glitter on the sea and water haze that completes at the fog end.
- **Snowy**: layered ridge backdrop, snow caps drawn but kept out of the collision mesh, and falling
  snow bought with count rather than size.
- **Desert**: sand streaming low across the road, dust plumes behind the car, the lift split into two
  shoulder lobes so it does not read as one sheet.
- **Sky and sun**: per-look sun disc and halo sizes, cloud fade-in height as a per-look value, and
  the rear mirror's far plane pulled in to 620 so the sky dome draws in it.

## Audio: in the tree now, still unheard

**In the tree, unheard.** 4c3d5b1, 2523343, f63bd03, 7071bce, merged from `audio-real`.

- **Engine**: the four bands were out of order, the "low" file pitched at 86 Hz above the "mid" at
  72 Hz, so the note went down when the revs went up. They are now generated loops at 45, 58, 72 and
  92 Hz with a full harmonic series. Share of energy above 200 Hz, which is what a phone speaker can
  actually produce, went from 2.2/9.5/30.1/100% to 23.3/29.2/37.9/44.5%.
- **Tyre squeal**: a real CC BY 3.0 skid loop, restarted at sample 0 on the same frame the marks start
  laying, and gated on ground contact so a car sliding through the air no longer squeals.
- **Impact**: a real CC0 crash instead of a synthesised thud, 35% of its energy above 200 Hz against
  0.0% before.
- **Neon menu music**: the old track was 4.0 s with looping off, so it played four seconds once and
  then went quiet for the session. Now a 50.5 s CC0 loop.

Nobody has heard any of this. There is no audio device on the build machine, so every claim above is
a spectrum or a level measurement, not a judgement of how it sounds. `docs/AUDIO-BRANCH.md` has the
listening instructions.

## Cars: every one of them now has an owner

**Proven.** 586e8a0, 5bb23eb.

All 46 cars are identified to a Sketchfab page, with the licence and the author read from the API
rather than assumed: `cars_generic` is 16 of 16 Daniel Zhabotinsky, CC BY. `cars_branded` is 30 cars,
13 CC BY, 16 CC BY-NC-SA and 1 CC BY-NC (maybach_s). The identification is not a title match: each
one was checked against the model's triangle count and material count, and the material count matched
exactly for all 46.

That leaves the real question, which is yours: `cars_branded/` carries real manufacturer shapes under
CC BY-NC licences that cannot sit under a GPL repository. `docs/CAR-LICENCES-DECISION.md` sets out
three routes with the real cost of each. No new full desktop build is published until you decide.
Patch updates are unaffected.

## What is measured but not changed, because it is yours

**Proposed. Nothing here is in the tree.**

- **The AI has almost no brake and its throttle floor is dead code.** The brake needs 180 km/h and a
  sharp corner at the same time; the themed loop tops out around 146, and only the fastest car in the
  fastest class crosses the threshold on some seeds. The throttle is clamped to a floor of 0.35 that
  can never be reached, so the sharpest corner still gets 53 to 68 percent power. Steering saturates at a 40 degree
  error and nothing else responds to it. The result is a car that holds whatever line it arrived on,
  then drives into a barrier, sits there for three seconds and is teleported back by the anti-stuck
  timer. `docs/AI-CORNERING-DIAGNOSIS.md` has the trace and five costed options.
  One of those options was tried on a scratch branch, merged nowhere: letting the AI reach its floor.
  Barrier contacts across the whole field went from 130 samples to none, and the E30's standstill
  samples from 34 to 5, but the field's pace moved by up to 16 km/h on some cars, so it is one seed's
  worth of evidence and it is described as that.
- **Fifty-one track files, eight shapes.** The twenty themed files are one 2,387.576 m loop dressed
  five ways and numbered four times. The twenty-four neon files are a second loop, 2,301.084 m. The
  rest are six named circuits: jarama 3,821.222 m with jarama_proc reproducing it to 0 mm, fuente_alamo
  3,850.728, dijon 3,804.354, cheste 4,004.867, spa_francorchamps 7,009.906, and braga, which an
  earlier measurement put at 2,809.630 m. Whether the a/b/c/d numbering was meant to be four layouts
  is yours to answer.
- **The field is slow.** Rivals average 83 to 96 km/h with a ceiling near 146, against a player car
  built for 240. The cause is in the cornering diagnosis above, not in the track.

## Desktop builds

There is a Linux zip and a Windows zip, both from the same commit, and the updater works on desktop.
The Windows build has never been run, because there is no Windows machine here.

## The tree, for reference

- `integration` at e80e5ef holds everything proven: `jarama-wip`, `audio-real` and `car-provenance`,
  merged with no conflicts, and it boots clean with no script errors.
- `kenney-traffic` is not merged. The traffic swap was rejected; what is left on it is a kit and a
  decision aid, neither proven.
- `master` is five commits from 2 December, the first execution pass and the first exports. It shares
  no history with the branch line because the repository was re-rooted after that day. It is not
  hiding anything, but it is not the game either.
- No export was run for any of this, and no release moved.

## Still open

- **Phone frame time has never been measured.** No phone here and software rendering numbers are
  meaningless, so the performance work is counted, not timed: draw calls, vertices, particle pools.
- **Car provenance**, waiting on your decision.
- **The AI cornering question**, waiting on your decision.
- **Kenney Car Kit swap**: dead as a traffic replacement.
