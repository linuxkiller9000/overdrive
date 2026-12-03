# Performance gate

`tools/bench_lowend.sh` runs one scripted race and fails on a budget breach.
It is a regression gate, not a performance claim.

## What it gates

| metric | budget | baseline (Neon District, 8-car race) |
| --- | --- | --- |
| draw calls, average per frame | 260 | 178 |
| vertices, average per frame | 1,400,000 | 1,091,000 |
| video memory, peak | 140 MB | 92 MB |

The budgets sit about 30-45% above the measured baseline, so ordinary content
work passes and a real regression fails.

Average FPS and the 1% low are written to `user://benchmark.txt` and printed,
but they are **not** gated. The gate runs on software rendering (Xvfb plus
llvmpipe) on one core, so its frame times say nothing about a real GPU. Draw
calls, vertices and video memory are counts, and those are valid there.

## How it runs

1. Xvfb on `:97`, `GALLIUM_DRIVER=llvmpipe`, `LIBGL_ALWAYS_SOFTWARE=1`.
2. The game starts with `--bench=<seconds>` (see `autoload/playtest.gd`). That
   flag jumps straight into the race with the bot driving, so the workload is
   identical every run.
3. The sampler waits for the first frame that submits geometry, skips the
   warmup, then records a frame-time series and one sample per second.
4. The shell script reads `user://benchmark.txt`, compares against the budgets
   and exits 0 (pass), 2 (breach) or 3 (setup problem).

## Usage

```
tools/bench_lowend.sh                 # 45s, exported build if it is fresh
tools/bench_lowend.sh --project       # run the source tree instead
tools/bench_lowend.sh --secs=90 --res=640x360
MAX_DRAW=300 tools/bench_lowend.sh    # override a budget
```

The script falls back to the source tree when `build/linux/overdrive.x86_64`
is missing or older than the newest script or scene, because a stale export
benches old code.

## Tests

`tools/test_all.sh` is the other half of the gate: script parse check, the GUT
unit suite in `tests/unit/`, the static GLES2 and roster audit, then a 45 s
headless race with the bot driving and a hard fail on any `SCRIPT ERROR`.

## Spa-Francorchamps baseline (jarama-wip, e944b42)

The Spa conversion is the heaviest circuit in the tree: 132k triangles of AC3D
geometry from the Speed Dreams recreation, 61 chunks at 300 m, 74 standalone
and atlas textures. Measured on the same llvmpipe harness as the gate
(1280x720, 12 s window, 2 s warmup, bot driving):

| metric | budget | Spa | gate |
| --- | --- | --- | --- |
| draw calls, average per frame | 260 | 259.5 (max 292) | pass |
| vertices, average per frame | 1,400,000 | 805,092 | pass |
| video memory, peak | 140 MB | 144.8 MB | **over by 3%** |

Draw calls came down from 338 to 259.5 across this pass: the race scene no
longer builds NeonDistrict alongside the selected track (-38), the chunk
culler now measures chunk-centre distance with 30 m hysteresis and culls at
380 m against a 400 m fog end (-40), and every Spa texture imports VRAM
compressed (mode=1, 74/74). Vertices are 805k, well inside budget.

Video memory is the one remaining breach and it is recorded rather than
fixed: 144.8 MB against a 140 MB budget. Texture payload is only 6.1 MB of
compressed .stex, so the peak is dominated by render targets and the frame
buffers, not by Spa's textures. Chunking finer (150 m, 184 chunks) made draw
calls worse (296 avg) for the same vram, so 300 m chunks stand.

Anything that makes Spa heavier from here is a regression against this
baseline, not against the Neon District numbers at the top of this file.

## Six real circuits, after the atlas conversion and the dressing pass

Same harness (`--bench=12 --bench-warmup=2`, 1280x720, llvmpipe, one core).
Re-measured after every circuit moved onto the atlas texture pipeline and after
TrackDressing was wired into Cheste and Fuente Alamo. Frame times from llvmpipe
are meaningless; draw calls, vertices and peak video memory are the numbers that
transfer.

| circuit | length | draw calls | vertices | peak vram |
| --- | --- | --- | --- | --- |
| Spa | 7,011 m | 165.8 | 1,114,552 | 104.4 MB |
| Braga | 2,809.6 m | 223.0 | 1,086,355 | 113.7 MB |
| Dijon | 3,804.4 m | 209.6 | 1,136,871 | 120.4 MB |
| Jarama | 3,821 m | 184.3 | 977,091 | 119.5 MB |
| Fuente Alamo | 3,852 m | 171.0 | 948,031 | 115.9 MB |
| Cheste | 4,004.9 m | 241.9 | 1,301,352 | 108.6 MB |

All six are inside the 260 draw call budget, the 1.4 M vertex budget and the
140 MB video memory budget. Spa's 144.8 MB breach above is closed by the atlas
conversion (104.4 MB now); that section stays as the record of the pre-atlas
baseline.

The dressing pass briefly cost 164 draw calls on Cheste (397 total) because every
tyre-wall box was its own MeshInstance. TrackDressing now batches all of its
boxes into one mesh per material, which is where Cheste's 241.9 and Fuente
Alamo's 171.0 come from.
