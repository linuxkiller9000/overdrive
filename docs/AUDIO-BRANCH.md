# Audio branch: real recordings in the existing slots

Branch `audio-real`. Nothing here is published, and no release is cut from it. It exists so the
sound can be heard and judged on Tuesday.

## How to listen

Run the game from this branch and stay on the main menu for a minute (neon music), then start a
race and drive one lap: rev through the gears for the engine bands, and drift or handbrake through a
corner for the tyre squeal.

    godot --path . res://ui/screens/MainMenu.tscn

Or build nothing and run the exported binary from this branch - there is no code path that depends
on a build step.

## Engine bands: measured, mapped, and NOT enabled

Four loops of one real recording (`racing-car-engine-sound-loops` by domasx2, CC0) were measured and
mapped to the four bands `vehicle/vehicle_audio.gd` crossfades. Measured fundamental of each:

| Band | Source file | Would be | Length | Pitch | Fades in at `rpm_norm` |
| --- | --- | --- | --- | --- | --- |
| idle | `loop_0.wav` | `audio/engines/engine_idle.wav` | 0.84 s | 43 Hz, no `pitch_scale` | always, gain falls as revs rise |
| low | `loop_1_0.wav` | `audio/engines/engine_low.wav` | 0.64 s | 60 Hz | around 0.35 |
| mid | `loop_3_0.wav` | `audio/engines/engine_mid.wav` | 0.59 s | 70 Hz | around 0.65 |
| high | `loop_5_0.wav` | `audio/engines/engine_high.wav` | 0.61 s | 77 Hz | above 0.55 |

`loop_2_0` (65 Hz) and `loop_4_0` (73 Hz) were left out: too close to their neighbours once the pitch
stretch below is applied.

Pitch mapping is unchanged from the old synthesised loops: `pitch_scale = (0.8 + rpm_norm * 0.9) *
pitch_bias` on low, mid and high only; idle plays at its recorded pitch. At the limiter the mid loop
plays at 1.385x and the high loop at 1.7x.

**Then the spectra were measured, and the swap was pulled.** Share of energy above 200 Hz, which is
roughly where a phone speaker starts working:

| Loop | above 200 Hz | spectral centroid |
| --- | --- | --- |
| new idle (43 Hz) | 0.0% | 44 Hz |
| new low (60 Hz) | 0.1% | 61 Hz |
| new mid (70 Hz) | 0.3% | 72 Hz |
| new high (77 Hz) | 0.4% | 78 Hz |
| old idle (synthesised) | 2.2% | 69 Hz |
| old low | 9.5% | 123 Hz |
| old mid | 30.1% | 206 Hz |
| old high | 100.0% | 327 Hz |

The recording is a filtered rumble with almost no harmonics. On the target device it would be close
to silence, so the four engine slots on this branch are **unchanged** - the synthesised loops stay.

Two ways forward, both needing ears: find a brighter CC0 engine recording, or layer this recording
under the synthesised loops so the real texture sits under the harmonics that make it audible.

## Tyre squeal

`audio/sfx/tire_screech.wav` is now `tires_squal_loop.wav` by audible-edge (Tom Haigh), CC BY 3.0,
2.92 s, mono 22050 Hz 16-bit. The recording starts on the squeal with no lead-in silence (first
20 ms is already at 18% of peak), so the loop begins on the attack rather than a swell.

Two code changes so it lines up with the marks:

1. `vehicle_audio.gd` restarts the screech player on the rising edge of drifting. Before, the loop
   ran silently at -45 dB between drifts and unmuted at whatever phase it was in, so the squeal
   could start mid-loop. Now it starts at sample 0, on the same frame the ribbons start laying.
2. `vehicle.gd` gates the squeal on ground contact, the same gate the marks use. Before, a car
   sliding through the air squealed but laid no marks.

Loop seam: the recording's end-to-start step was 0.187 of peak (an audible click every 3 s), so the
file is crossfaded over 80 ms; the wrap step is now 0.005 against a median adjacent-sample step of
0.074, i.e. smaller than the waveform's own sample-to-sample motion.

## Impact

`audio/sfx/impact_heavy.wav` is now `qubodup-crash.ogg` by qubodup, CC0, 0.58 s, mono 22050 Hz 16-bit,
peak normalised then soft-clipped (tanh, drive 2.6) so the body of the crash sits at the level of the
thud it replaces: 0.146 RMS at 0.91 peak against the old 0.164 at 0.74.

The old file was a synthesised thud: 0.0% of its energy above 200 Hz, centroid 96 Hz. The new one is
35% above 200 Hz, centroid 664 Hz, which is what makes it read as a crash on a phone speaker rather
than a bump you feel more than hear.

## Neon music

`audio/music/neon_synthwave_house.ogg` - `synthwavehouse_0.ogg` by Fupi, CC0, 50.5 s, imported with
loop enabled. The seven menu screens now ask for it instead of `menu_neon_pulse.wav`.

That is a bigger change than a swap: the old `menu_neon_pulse.wav` is 4.0 s with `loop_mode=0` in
its import settings and `Audio.play_music()` never sets a loop mode, so the current menu music plays
for four seconds once and then stops. The new track loops for its full 50 s. If the loop is not
wanted, set `loop=false` in `neon_synthwave_house.ogg.import`.

`race_overdrive_rush.wav` and `race_final_lap.wav` are untouched.

## Levels

The replaced tyre file is gain-matched to the file it replaces, measured as RMS over the whole file,
so the mix balance does not move: 0.198 RMS at 0.76 peak. The engine loops are untouched.

## What is not measured

Nobody has heard this. There is no audio device on the build machine, so every claim above is
measurement of the files and reading of the code: pitch, level, loop seams, which slot loads what.
Whether it sounds better than the old synthesised loops is a judgement that needs ears.
