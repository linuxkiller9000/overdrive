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

## Engine bands, file by file

Four loops of one real recording (`racing-car-engine-sound-loops` by domasx2, CC0), mapped to the
four bands `vehicle/vehicle_audio.gd` already crossfades. Measured fundamental of each file:

| Band | Source file | File in repo | Length | Pitch | Fades in at `rpm_norm` |
| --- | --- | --- | --- | --- | --- |
| idle | `loop_0.wav` | `audio/engines/engine_idle.wav` | 0.84 s | 43 Hz, no `pitch_scale` | always, gain falls as revs rise |
| low | `loop_1_0.wav` | `audio/engines/engine_low.wav` | 0.64 s | 60 Hz | around 0.35 |
| mid | `loop_3_0.wav` | `audio/engines/engine_mid.wav` | 0.59 s | 70 Hz | around 0.65 |
| high | `loop_5_0.wav` | `audio/engines/engine_high.wav` | 0.61 s | 77 Hz | above 0.55 |

`loop_2_0` (65 Hz) and `loop_4_0` (73 Hz) are unused: the four chosen are spread far enough apart
that the pitch stretch below does not fold two bands onto the same note.

Pitch mapping is unchanged from the old synthesised loops: `pitch_scale = (0.8 + rpm_norm * 0.9) *
pitch_bias`, applied to low, mid and high only; idle plays at its recorded pitch. At the limiter
(`rpm_norm` 1.0) the mid loop plays at 1.385x and the high loop at 1.7x, so the recorded 70 and 77
Hz become roughly 97 and 131 Hz.

Old bands measured, for comparison: idle 48 Hz, low 86 Hz, mid 72 Hz, high 114 Hz - the old "low"
file was pitched *above* the old "mid", so the crossfade order was not monotonic. The new set is
monotonic: 43 < 60 < 70 < 77.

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

## Neon music

`audio/music/neon_synthwave_house.ogg` - `synthwavehouse_0.ogg` by Fupi, CC0, 50.5 s, imported with
loop enabled. The seven menu screens now ask for it instead of `menu_neon_pulse.wav`.

That is a bigger change than a swap: the old `menu_neon_pulse.wav` is 4.0 s with `loop_mode=0` in
its import settings and `Audio.play_music()` never sets a loop mode, so the current menu music plays
for four seconds once and then stops. The new track loops for its full 50 s. If the loop is not
wanted, set `loop=false` in `neon_synthwave_house.ogg.import`.

`race_overdrive_rush.wav` and `race_final_lap.wav` are untouched.

## Levels

Every replaced file is gain-matched to the file it replaces, measured as RMS over the whole file, so
the mix balance does not move: engine loops 0.251 RMS (the old synthesised value) at 0.45 peak,
tyre loop 0.198 RMS at 0.76 peak. Engine loops were already continuous at the wrap (step 0.002 to
0.008 of peak, smaller than the waveform's own motion); they still get a 25 ms crossfade.

## What is not measured

Nobody has heard this. There is no audio device on the build machine, so every claim above is
measurement of the files and reading of the code: pitch, level, loop seams, which slot loads what.
Whether it sounds better than the old synthesised loops is a judgement that needs ears.
