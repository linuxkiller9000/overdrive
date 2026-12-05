# Per-frame particle budget per track

Live particle counts by preset, from `autoload/Settings.gd` (`get_particle_budget()`: low 24,
medium 64, high 128) times each system's multiplier. Low is the default preset.

| Track | Systems | Low | Medium | High | High x 4 split-screen seats | Emission per second (low) |
| --- | --- | --- | --- | --- | --- |
| coastal_sunset_a | none | 0 | 0 | 0 | 0 | 0 |
| snowy_pass_a | SnowParticles | 960 | 2560 | 3000 | 12000 | 160 |
| desert_canyon_a | DustSheet + DustLift x2 | 336 + 72 | 896 + 192 | 1792 + 384 | 8704 | 373 + 55 |
| rainy_downtown_a | RainParticles | 72 | 192 | 384 | 1536 | 131 |
| industrial_docks_a | RainParticles | 72 | 192 | 384 | 1536 | 131 |
| the five neon tracks | legacy builders, rain only on the rainy one | unmeasured | unmeasured | unmeasured | unmeasured | unmeasured |

The count columns are the particle POOL: in Godot 3 a CPUParticles `amount` is the pool size, so live
particles can never exceed it. The emission rate column is `amount / lifetime`, which is what the
system actually spawns per second, and it is the number that bites on a phone: the dust sheet spawns
373 per second at low from a pool of only 336, because its lifetime is 0.9 s, while the snow spawns
160 per second from a pool of 960 because its lifetime is 6 s. Busiest system first, not biggest pool
first.

The split-screen column is the one that matters on a phone: the systems live once in the shared track scene,
but every split-screen seat renders that world again, so the particle work is paid per seat. Snowy on
high in four seats is 12000 live particles drawn, not 3000.

Multipliers: snow 40x capped at 3000, dust sheet 14x, dust lift 3x, rain 3x.

Caveats that matter when reading this table:

- Split screen does not multiply the particle *count*, because the weather systems live in the shared
  track scene and there is one of each. It does multiply the drawing, because every seat's viewport
  renders the same world again, so the particle draw calls and their vertex work are paid per seat.
  Four seats on the snowy pass is 960 live particles drawn four times.
- The counts are judgement, not measurement. Nobody has profiled these on a phone, and this box runs
  software OpenGL on one core, so its frame times say nothing about an Android GPU.
- Every system is a CPUParticles with one multimesh, so one draw call each, regardless of count.
- Two CPUParticles facts that cost time here: there is no per-flake distance fade in GLES2 (the
  multimesh instance transform lands after vertex()), and a pixel diff cannot measure a particle
  system (no seed property in 3.6.3, and one near particle can cover 20000 pixels). See the notes in
  `tracks/themed/themed_builder.gd` above `_snow_fx`.

## Tyre smoke and skid marks (v0.7.48)

- Tyre smoke: two CPUParticles per car (one per rear wheel), pool `max(40, budget*2)` each, so 80 per car at low,
  128 at medium, 256 at high (v0.7.49), lifetime 1.3 s, only while a car slides. World-space puffs (they stay where the
  tyre left them and trail), damping 2.2. Lumpy puff texture generated at runtime, normal blend, vertex colour alpha fade.
  Colour and alpha per surface: grey tarmac, wet spray, white snow spray, warm desert dust (group surface_<theme>).
- Skid marks: `vfx/skid_marks.gd`, one shared node per scene. Ribbons per grounded rear wheel, built in chunks
  of 36 segments, one new segment per 0.45 m of sliding, only the chunk being filled is rebuilt. Pool of 24
  chunks for the whole scene (all cars share it), oldest recycled, so at most 24 extra draw calls and about
  10,400 vertices. No per-frame mesh work while no car is sliding.

### Scene-wide smoke cap (v0.7.50)

Only 2 cars (low), 3 (medium) or 4 (high) may smoke at the same moment, however many slide. The player always
holds a slot (the oldest AI car is bumped if the slots are full). Hard worst case of live smoke puffs:
low 2 x 2 wheels x 40 = 160, medium 3 x 2 x 128 = 768 is NOT reached because the pool is max(40, budget*2) = 128
only at medium budget 64, so 768; high 4 x 2 x 256 = 2048. Skid ribbons are separate and already capped at 24 draw calls.
Phone frame time with this cap is NOT measured (no phone here, llvmpipe numbers are not valid).
