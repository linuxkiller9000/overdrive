#!/usr/bin/env python3
"""Generate the four synthesised engine band loops.

Why synthesised: a phone speaker is effectively deaf below about 200 Hz, and the only
CC0 engine recording available (racing-car-engine-sound-loops) measured 0.0-0.4% of its
energy above 200 Hz. These loops carry a full harmonic series, so they stay audible on a
phone while still reading as an engine on headphones.

The bands ascend: idle < low < mid < high. The files this replaces had low at 86 Hz sitting
above mid at 72 Hz, so the note fell when the revs rose.

Every partial completes a whole number of cycles over the loop, so the wrap is exact and no
crossfade is needed.

    python3 tools/gen_engine_loops.py          # writes audio/engines/engine_*.wav
"""
import math
import os
import struct
import wave

SR = 22050
LEN_S = 1.0                      # whole seconds; each f0 below divides 1 s exactly
BANDS = [("engine_idle", 45.0), ("engine_low", 58.0), ("engine_mid", 72.0), ("engine_high", 92.0)]
PEAK = 0.88                      # bus runs at -6 dB; 0.88 peak leaves headroom and matches the old RMS
NHARM = 40


def partial_gain(f: float) -> float:
    """1/k roll-off with a broad 300-900 Hz formant and a roll-off above 3 kHz."""
    g = 1.0
    if 300.0 <= f <= 900.0:
        g *= 2.0
    elif f < 300.0:
        g *= 0.5 + 0.5 * (f / 300.0)
    if f > 3000.0:
        g *= max(0.0, 1.0 - (f - 3000.0) / 3000.0)
    return g


def render(f0: float) -> list:
    n = int(SR * LEN_S)
    out = [0.0] * n
    for k in range(1, NHARM + 1):
        f = f0 * k
        if f >= SR / 2.0:
            break
        a = partial_gain(f) / (k ** 1.0)
        w = 2.0 * math.pi * f / SR
        # slight phase spread so the peak does not stack into one spike
        ph = (k * 0.7) % (2.0 * math.pi)
        for i in range(n):
            out[i] += a * math.cos(w * i + ph)
    peak = max(abs(v) for v in out) or 1.0
    # soft clip: the raw sum is peaky, and a phone gets nothing from a peaky waveform at
    # the level this bus runs. tanh lifts the body (RMS) while keeping the harmonics.
    drive = 3.2
    out = [math.tanh((v / peak) * drive) for v in out]
    peak = max(abs(v) for v in out) or 1.0
    scale = PEAK / peak
    return [int(max(-32768, min(32767, round(v * scale * 32767)))) for v in out]


def main() -> None:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for name, f0 in BANDS:
        path = os.path.join(root, "audio", "engines", name + ".wav")
        samples = render(f0)
        w = wave.open(path, "wb")
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(samples), *samples))
        w.close()
        rms = math.sqrt(sum(v * v for v in samples) / len(samples)) / 32767.0
        print("%-14s f0 %5.1f Hz  %.2fs  rms %.3f" % (name, f0, LEN_S, rms))


if __name__ == "__main__":
    main()
