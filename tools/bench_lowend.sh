#!/usr/bin/env bash
# OVERDRIVE low-end benchmark gate.
#
# Runs one scripted race on the GLES2 path under software rendering (Xvfb +
# llvmpipe) and fails on a budget breach. It gates on the numbers that do not
# depend on the rasteriser: draw calls, vertices and video memory. FPS and
# the 1% low are logged for the record but never gated, because llvmpipe frame
# times say nothing about a real GPU.
#
#   tools/bench_lowend.sh              # 45s run, exported build when it is fresh
#   tools/bench_lowend.sh --project    # run the source tree instead of an export
#   tools/bench_lowend.sh --secs=90    # longer window
#   tools/bench_lowend.sh --res=640x360  # faster loop on a software renderer
#
# Budgets can be overridden from the environment: MAX_DRAW, MAX_PRIM, MAX_VRAM_MB.
# Exit codes: 0 pass, 2 budget breach, 3 setup problem.
set -uo pipefail
cd "$(dirname "$0")/.."
ROOT="$(pwd)"

SECS=45
WARMUP=4
RES=1280x720
MODE=auto
for a in "$@"; do
  case "$a" in
    --project) MODE=project ;;
    --export) MODE=export ;;
    --secs=*) SECS="${a#*=}" ;;
    --warmup=*) WARMUP="${a#*=}" ;;
    --res=*) RES="${a#*=}" ;;
    *) echo "[bench] unknown option: $a"; exit 3 ;;
  esac
done

MAX_DRAW="${MAX_DRAW:-260}"
MAX_PRIM="${MAX_PRIM:-1400000}"
MAX_VRAM_MB="${MAX_VRAM_MB:-140}"

GODOT_X11="${GODOT_X11:-$HOME/tools/Godot_v3.6.3-stable_x11.64}"
EXPORT_BIN="$ROOT/build/linux/overdrive.x86_64"
LOG_DIR="${BENCH_LOG_DIR:-/tmp/overdrive-bench}"
USER_DIR="$HOME/.local/share/godot/app_userdata/OVERDRIVE"
RESULT="$USER_DIR/benchmark.txt"

mkdir -p "$LOG_DIR"

# A stale export silently benches old code, so check freshness unless forced.
if [ "$MODE" != "project" ]; then
  if [ ! -x "$EXPORT_BIN" ]; then
    if [ "$MODE" = "export" ]; then
      echo "[bench] no exported build at $EXPORT_BIN (run tools/build_all.sh)"; exit 3
    fi
    echo "[bench] no exported build, falling back to the source tree"
    MODE=project
  else
    NEWEST=$(find "$ROOT" -name '*.gd' -o -name '*.tscn' -o -name '*.tres' 2>/dev/null | grep -v '/build/' | xargs ls -t 2>/dev/null | head -1)
    if [ -n "$NEWEST" ] && [ "$NEWEST" -nt "$EXPORT_BIN" ]; then
      if [ "$MODE" = "export" ]; then
        echo "[bench] exported build is older than $NEWEST (run tools/build_all.sh)"; exit 3
      fi
      echo "[bench] exported build is older than $NEWEST, falling back to the source tree"
      MODE=project
    fi
  fi
fi

if [ "$MODE" = "project" ]; then
  BIN="$GODOT_X11"
  [ -x "$BIN" ] || { echo "[bench] no x11 Godot at $BIN"; exit 3; }
  RUN=("$BIN" --path "$ROOT" --resolution "$RES" --audio-driver Dummy --bench="$SECS" --bench-warmup="$WARMUP")
  LABEL="source tree ($(basename "$BIN"))"
else
  RUN=("$EXPORT_BIN" --resolution "$RES" --audio-driver Dummy --bench="$SECS" --bench-warmup="$WARMUP")
  LABEL="export ($EXPORT_BIN)"
fi

DISP=":97"
Xvfb "$DISP" -screen 0 ${RES}x24 >"$LOG_DIR/xvfb.log" 2>&1 &
XVFB_PID=$!
sleep 1.5
trap 'kill $XVFB_PID 2>/dev/null || true' EXIT

rm -f "$RESULT"
echo "[bench] $LABEL, ${SECS}s window at $RES, llvmpipe"
START=$(date +%s)
DISPLAY="$DISP" GALLIUM_DRIVER=llvmpipe LIBGL_ALWAYS_SOFTWARE=1 \
  timeout $((SECS + 120)) "${RUN[@]}" >"$LOG_DIR/bench_lowend.log" 2>&1
RC=$?
END=$(date +%s)
echo "[bench] run finished in $((END - START))s (rc=$RC), log: $LOG_DIR/bench_lowend.log"

grep -E '^\[Bench\]' "$LOG_DIR/bench_lowend.log" | tail -12

if [ ! -f "$RESULT" ]; then
  echo "[bench] FAIL no benchmark.txt written; the run did not reach the sampler"
  grep -E 'SCRIPT ERROR|ERROR|Cannot open' "$LOG_DIR/bench_lowend.log" | head -10
  exit 2
fi

get() { grep -E "^$1=" "$RESULT" | head -1 | cut -d= -f2; }
DRAW_AVG=$(get draw_calls_avg)
DRAW_MAX=$(get draw_calls_max)
PRIM_AVG=$(get vertices_avg)
PRIM_MAX=$(get vertices_max)
VRAM=$(get vram_peak_mb)
AVG_FPS=$(get avg_fps)
LOW_FPS=$(get one_percent_low_fps)

echo "[bench] --- result ($LABEL) ---"
echo "[bench] frames=$(get frames) avg_fps=$AVG_FPS (informational) 1%low=$LOW_FPS (informational)"
echo "[bench] draw calls  avg=$DRAW_AVG max=$DRAW_MAX   budget $MAX_DRAW"
echo "[bench] vertices    avg=$PRIM_AVG max=$PRIM_MAX   budget $MAX_PRIM"
echo "[bench] vram peak   ${VRAM}MB   budget ${MAX_VRAM_MB}MB"

BREACH=0
awk -v v="$DRAW_AVG" -v m="$MAX_DRAW" 'BEGIN{exit !(v+0 > m+0)}' && { echo "[bench] BUDGET BREACH draw calls avg $DRAW_AVG > $MAX_DRAW"; BREACH=1; }
awk -v v="$PRIM_AVG" -v m="$MAX_PRIM" 'BEGIN{exit !(v+0 > m+0)}' && { echo "[bench] BUDGET BREACH vertices avg $PRIM_AVG > $MAX_PRIM"; BREACH=1; }
awk -v v="$VRAM" -v m="$MAX_VRAM_MB" 'BEGIN{exit !(v+0 > m+0)}' && { echo "[bench] BUDGET BREACH vram peak ${VRAM}MB > ${MAX_VRAM_MB}MB"; BREACH=1; }

if [ "$BREACH" -eq 0 ]; then
  echo "[bench] PASS within budget"
  exit 0
fi
exit 2
