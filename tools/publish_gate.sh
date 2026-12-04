#!/usr/bin/env bash
# Publish gate: boots the REAL exported game (the v0.6.1 base build) with the exact .pck you are
# about to upload mounted through the same state file the in-game updater uses, on a fresh user://
# directory, and requires it to reach the main menu with zero script or load errors.
# Exit 0 only on a verified boot. Any inability to run the check is a FAIL, never a pass.
#   tools/publish_gate.sh build/patch/overdrive-patch-<sha>.pck
set -uo pipefail
cd "$(dirname "$0")/.."
PCK="${1:-}"
BASE_EXE="${BASE_EXE:-build/linuxtest/overdrive.x86_64}"
fail() { echo "[publish_gate] FAIL: $*"; exit 1; }
[ -n "$PCK" ] && [ -f "$PCK" ] || fail "no pak given or file missing: '$PCK'"
[ -x "$BASE_EXE" ] || fail "base game export missing at $BASE_EXE, cannot run the boot check"
[ -f "${BASE_EXE%.x86_64}.pck" ] || fail "base game pck missing next to $BASE_EXE"
command -v xvfb-run >/dev/null || fail "xvfb-run not installed, cannot run the boot check"
python3 - "$PCK" <<'PY' || fail "the pak file is truncated or its index is damaged"
import struct, sys, os
p = sys.argv[1]
size = os.path.getsize(p)
d = open(p, 'rb').read()
magic, version = struct.unpack('<II', d[:8])
if magic != 0x43504447:
    print("not a pck file"); sys.exit(1)
off = 8 + 12 + 64
if version >= 2:
    off = struct.unpack('<I', d[off:off + 4])[0]
cnt = struct.unpack('<I', d[off:off + 4])[0]
off += 4
bad = 0
for _ in range(cnt):
    plen = struct.unpack('<I', d[off:off + 4])[0]; off += 4
    name = d[off:off + plen].rstrip(b'\x00').decode(); off += plen
    o, s = struct.unpack('<QQ', d[off:off + 16]); off += 16 + 16
    if o + s > size:
        bad += 1; print("entry runs past the end of the file:", name)
print("[publish_gate] pak index ok: %d entries, %d bytes" % (cnt, size))
sys.exit(1 if bad else 0)
PY
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" XDG_DATA_HOME="$TMP/data" XDG_CONFIG_HOME="$TMP/cfg"
mkdir -p "$HOME"
UD="$XDG_DATA_HOME/godot/app_userdata/OVERDRIVE"
mkdir -p "$UD/patches"
NAME=$(basename "$PCK")
SIZE=$(stat -c %s "$PCK")
cp "$PCK" "$UD/patches/$NAME"
printf '{"file": "%s", "tag": "gate", "bytes": %s}' "$NAME" "$SIZE" > "$UD/patches/state.json"
touch "$UD/gate_run"
LOG="$TMP/boot.log"
timeout "${GATE_SECONDS:-90}" xvfb-run -a "$BASE_EXE" --audio-driver Dummy --resolution 1280x720 >"$LOG" 2>&1
RC=$?
RES="$UD/gate_result.json"
[ -f "$RES" ] || { tail -15 "$LOG"; fail "the game never reached the main menu (exit $RC, no result written)"; }
python3 - "$RES" "$NAME" <<'PY' || fail "boot check reported problems"
import json, sys
r = json.load(open(sys.argv[1]))
ok = True
if r.get("mounted") != sys.argv[2]:
    print("pak not mounted, updater reports:", repr(r.get("mounted"))); ok = False
if r.get("scripts", 0) < 100 or r.get("scenes", 0) < 20:
    print("suspiciously few files checked:", r.get("scripts"), r.get("scenes")); ok = False
for f in r.get("fails", [])[:15]:
    print("does not load:", f); ok = False
if r.get("textures", 0) < 100:
    print("suspiciously few textures checked:", r.get("textures")); ok = False
print("[publish_gate] checked %s scripts, %s scenes, %s textures (%s with a real mip chain)" % (r.get("scripts"), r.get("scenes"), r.get("textures"), r.get("mipmapped")))
sys.exit(0 if ok else 1)
PY
echo "[publish_gate] PASS: $NAME mounted on a clean user://, reached the main menu, every script and scene loads"
