# What changed since Friday

One page, in terms of what you would notice playing, not in terms of commits. Everything in the first
six sections is published and reachable through the updater. The audio section is a branch waiting
for you, and the last section is what is still open.

## Rain: it looks like rain now

The track was called Rainy Downtown and nothing fell on it. Now: streaks that lean with the car's
speed, wet asphalt with standing water at the kerb, and a street that reads as a city rather than a
road in a void - a street wall with plinths, kerbs and sidewalks, lane markings, two junctions with
zebra crossings and working traffic lights, bus stops, parking signs, plane trees, and cars parked
along the parking lane.

Two things were wrong underneath and are fixed: the rain was being drawn from an emission box that
rotated with the streak direction, so at 93 km/h the box turned into a horizontal slab and the rain
left the frame (the streak now rotates in the material, not the node); and the density was being
counted over the emission box instead of the volume you can actually see, which is about 25 m wide,
15 m tall and 40 m deep. At 72 drops that is one drop per 200 cubic metres, which is why earlier
attempts looked like dust rather than rain.

Parked cars are now placed every 24-46 m, never in corners so the racing line stays clear.

## Tyre marks and smoke

The code for both existed and was effectively invisible: the skid mark was a one-pixel line strip for
the whole car, rebuilt every frame and wiped after 96 points; the smoke was a glow dot with no alpha
fade, which read as white sparkles.

Now each grounded rear wheel lays its own soft-edged ribbon where the tyre meets the road, in 0.45 m
segments grouped into 36-segment chunks, and only the chunk being filled is rebuilt. Colour and
opacity change per surface: dark wet tarmac and softer ribbons on rainy and docks, light grey-blue
ruts with white spray on snow, warm tan scuffs with dust plumes on desert. The smoke trails behind
the car in world space instead of hugging the bumper, swelling and fading as it goes.

Cost is bounded on purpose: a pool of 24 chunks for the whole scene, oldest recycled, so at most 24
extra draw calls and about 10,400 vertices no matter how many cars slide. Smoke is capped scene-wide
at 2, 3 or 4 sliding cars depending on the graphics tier, and the player always holds a slot by
bumping the oldest AI car, so the worst case is 160 live puffs at the low tier.

## Black is a colour, not a hole

Two "black slab in the corner" investigations in one night both turned out to be cars: a traffic car's
roof, then a parked prop. The paint was so dark that under overcast lighting it stopped reading as an
object at all. Fixed for the parked cars (body 0.22/0.22/0.25, glass 0.13/0.15/0.19, sill and wheels
0.115), and the rule is now written into the style guide: the darkest body value on any car is 0.22,
because below about 0.10 a car becomes a hole in the frame. That applies to the player roster and the
traffic as well.

## Docks, coastal, snowy, desert

- **Docks**: a real harbour yard - apron, container stacks, gantry cranes at 50 m, warehouse sign
  band, roof plant, drums and yard lines - with damp patches instead of blown white blobs.
- **Coastal**: sun glitter on the sea (grazing-angle sheen plus broken mirror sparkle), and water
  haze that completes at the fog end so the far water meets the sky instead of cutting off.
- **Snowy**: layered ridge backdrop with snow caps drawn but kept out of the collision mesh, ridge
  noise from 22 m so the band edges stop looking like ruled lines, a snow material with a proper
  shadow side, and falling snow bought with count rather than size.
- **Desert**: sand streaming low across the road, dust plumes behind the car, and the dust lift split
  into two shoulder lobes so it does not read as a single sheet.
- **Sky and sun**: per-look sun disc and halo sizes, cloud fade-in height as a per-look value, and
  the rear mirror's far plane pulled in to 620 so the sky dome actually draws in it.

## Desktop builds

There is a Linux zip and a Windows zip, both from the same commit, and the updater works on desktop:
it mounts a patch at the next launch after you tap download. The Windows build has never been run -
there is no Windows machine here - so treat it as untested.

## Audio: on branch `audio-real`, not shipped

Nothing here is in the updater. It waits for you.

- **Engine**: the four bands were out of order - the "low" file was pitched at 86 Hz, above the "mid"
  at 72 Hz - so the note went down when the revs went up. They are now generated loops at 45, 58, 72
  and 92 Hz with a full harmonic series, which matters because a phone speaker is effectively deaf
  below 200 Hz. Share of energy above 200 Hz went from 2.2/9.5/30.1/100% to 23.3/29.2/37.9/44.5%.
  The idle band was the one at risk: at 2.2% it would have been close to silent on a phone.
- **Tyre squeal**: a real CC BY 3.0 skid loop, restarted at sample 0 on the same frame the marks
  start laying (before, it unmuted at whatever phase it happened to be in), and gated on ground
  contact like the marks, so a car sliding through the air no longer squeals.
- **Impact**: a real CC0 crash instead of a synthesised thud. 35% of its energy above 200 Hz against
  0.0% before - the old one was a bump you felt more than heard.
- **Neon menu music**: the old track was 4.0 s with looping off and nothing in the code setting a
  loop, so it played four seconds once and then went quiet for the rest of the session. It is now a
  50.5 s CC0 loop.

Nobody has heard any of this. There is no audio device on the build machine, so every claim above is
a spectrum or a level measurement, not a judgement of how it sounds.

## Still open

- **Phone frame time has never been measured.** No phone here and software rendering numbers are
  meaningless, so the performance work is counted, not timed: draw calls, vertices, particle pools.
- **Car provenance.** `cars_branded/` is CC BY-NC art carrying real manufacturer shapes, which cannot
  sit under a GPL repo. `cars_generic/CREDITS.md` lists 16 cars with author and licence UNKNOWN.
  No new full desktop build is being published until this is decided; patch updates are unaffected.
- **Kenney Car Kit swap**: not started. kenney.nl blocked the download here, and a kit from an
  unchecked mirror would defeat the point, which is provenance.
- **Rival AI speed table** and the **wet road** are not started.
