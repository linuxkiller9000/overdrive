# Per-frame particle budget per track

Live particle counts by preset, from `autoload/Settings.gd` (`get_particle_budget()`: low 24,
medium 64, high 128) times each system's multiplier. Low is the default preset.

| Track | Systems | Low | Medium | High | High x 4 split-screen seats |
| --- | --- | --- | --- | --- | --- |
| coastal_sunset_a | none | 0 | 0 | 0 | 0 |
| snowy_pass_a | SnowParticles | 960 | 2560 | 3000 | 12000 |
| desert_canyon_a | DustSheet + DustLift | 336 + 72 | 896 + 192 | 1792 + 384 | 8704 |
| rainy_downtown_a | RainParticles | 72 | 192 | 384 | 1536 |
| industrial_docks_a | RainParticles | 72 | 192 | 384 | 1536 |
| the five neon tracks | legacy builders, rain only on the rainy one | unmeasured | unmeasured | unmeasured | unmeasured |

The last column is the one that matters on a phone: the systems live once in the shared track scene,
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
