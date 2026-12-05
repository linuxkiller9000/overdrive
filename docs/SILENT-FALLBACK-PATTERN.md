# The silent-fallback pattern

A shape that has cost us three debugging sessions in one day, written down separately from the
particles because it is not about particles.

## The shape

1. A lookup that returns nothing. `find_node("RaceManager")` returns null because the node is not
   named that, or does not exist yet at the frame you ask.
2. A guard that treats null as "not now". `if rm != null:` does nothing, prints nothing, and retries
   forever.
3. A fallback that returns something plausible. "The first node with a `speed_kmh` property" is not
   the player car, it is an AI car, and it answers the question with a confident wrong number.
4. No error anywhere. The feature looks enabled. The render looks almost right. The number looks like
   a measurement.

The cost is not the bug. The cost is that every later claim built on that run is wrong and none of
them announce it: a "220 km/h" frame with the camera behind a different car, a traffic-off pass that
was never applied, a speed reading from the wrong vehicle, a gate line that a `grep -q` swallowed and
reported as passing.

## What to do instead

- Look things up by the property that makes them the right object, not by a guessed node name.
  Walking the tree for a node whose `player_car` is non-null cannot silently find the wrong car.
- Prefer no fallback to a plausible one. If the correct object cannot be found, print and stop. A
  loud failure costs one run; a silent fallback costs every run after it.
- Put a confirmation line on every harness switch. The traffic-off pass now prints
  "traffic off, player car kept" the moment it applies. If the line is missing from the log, the
  switch did not fire, and that is visible in one grep instead of invisible for a whole session.
- Assert the state you claim to have produced. If a frame is supposed to be held at 220 km/h, the
  HUD in the image is the evidence, not the flag you passed on the command line.
- Check exit status, not output text. `grep -q` in a pipeline will swallow a failure and hand you a
  success line.
- When a measurement is surprising, ask which build produced it before believing the number. Three
  wrong claims today were all a value quoted without checking the commit it came from.

## One-line test

Before reporting a number, name the exact line of output that proves it, and the exact line that
proves the switch which produced it was on. If either is missing, the number is a guess.
