#!/usr/bin/env python3
"""Build the small update .pck for a release.

The patch holds only the files that changed since the base commit: scripts,
scenes and data. Art, audio, engine and manifest changes are never in it, so a
patch cannot fix them; the tool prints what it skipped so the release notes can
say "reinstall needed" when it matters.

    python3 tools/make_patch.py --base 3a3c20e

Read docs/RELEASING.md before building one. The released line is `patch-look`,
not `integration`: integration carries engine-audio code the owner has not heard
yet, and this tool ships scripts while dropping audio files, so a pak built from
integration would change how the car sounds with nothing in it to check the sound
by.

Packing is done by tools/make_patch.gd (Godot's PCKPacker) because Godot's
export presets always pull the whole project in; this script picks the files,
then reads the .pck back and lists what actually landed inside it.
"""
import argparse
import os
import struct
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.path.expanduser("~/tools/Godot_v3.6.3-stable_x11.64")

KEEP_EXT = {".gd", ".tscn", ".tres", ".json", ".cfg", ".shader", ".gdshader",
            ".material", ".escn", ".theme", ".translation", ".import"}
DROP_PREFIX = ("build/", "tools/", "tests/", "dev/", "addons/", "assets/", "cars_branded/",
               "cars_generic/", "audio/music/", "audio/sfx/", "fonts/", ".import/")
DROP_EXT = {".png", ".jpg", ".jpeg", ".webp", ".exr", ".hdr", ".wav", ".ogg", ".mp3", ".glb",
            ".gltf", ".pck", ".apk", ".zip", ".exe", ".x86_64", ".so", ".ttf",
            ".otf", ".md5", ".sample"}
MAX_FILE = 1_500_000


def sh(cmd):
    return subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)


def pick(paths):
    keep, skipped = [], []
    for p in paths:
        ext = os.path.splitext(p)[1].lower()
        full = os.path.join(ROOT, p)
        size = os.path.getsize(full) if os.path.exists(full) else 0
        if p in ("project.godot", "export_presets.cfg"):
            skipped.append((p, "project settings only load from the APK - reinstall needed"))
        elif p.startswith(DROP_PREFIX) or ext in DROP_EXT:
            skipped.append((p, "art, audio or build file"))
        elif ext not in KEEP_EXT:
            skipped.append((p, "type not patched"))
        elif size > MAX_FILE:
            skipped.append((p, "too big (%d B)" % size))
        else:
            keep.append(p)
    return keep, skipped


def read_pck(path):
    """List (name, size) inside a Godot 3 .pck without loading the whole file."""
    with open(path, "rb") as f:
        head = f.read(8)
        magic, version = struct.unpack("<II", head)
        if magic != 0x43504447:
            raise ValueError("not a pck (magic %x)" % magic)
        if version >= 2:
            f.seek(8 + 12 + 64)
            file_base = struct.unpack("<I", f.read(4))[0]
            f.seek(file_base)
        else:
            # PCKPacker format 1 puts the index straight after the header.
            f.seek(8 + 12 + 64)
        count = struct.unpack("<I", f.read(4))[0]
        out = []
        for _ in range(count):
            plen = struct.unpack("<I", f.read(4))[0]
            name = f.read(plen).rstrip(b"\x00").decode("utf-8", "replace")
            off, size = struct.unpack("<QQ", f.read(16))
            f.read(16)
            out.append((name, size))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True, help="commit or tag the patch is a diff from")
    ap.add_argument("--out", default="build/patch", help="output directory")
    ap.add_argument("--name", default=None, help="pck file name (default overdrive-patch-<sha>.pck)")
    a = ap.parse_args()

    if not sh(["git", "rev-parse", a.base]).stdout.strip():
        sys.exit("unknown base " + a.base)
    head = sh(["git", "rev-parse", "--short", "HEAD"]).stdout.strip()
    diff = sh(["git", "diff", "--name-only", "--diff-filter=d", a.base, "HEAD"])
    if diff.returncode != 0:
        sys.exit("git diff failed: " + diff.stderr.strip())
    paths = [p for p in diff.stdout.splitlines() if p.strip()]
    keep, skipped = pick(paths)
    if not keep:
        sys.exit("nothing patchable changed since " + a.base)

    # A reimported texture is a pair: the .import remap (text, patched above) and
    # the .stex it points at (binary, dropped as art). Ship the pair together or
    # the patch would carry a remap pointing at a texture that is not there.
    # Godot mounts the patch with load_resource_pack(path, true), which replaces
    # the base pack's copy of the same path - verified in dev/pak_test.gd.
    carried = []
    for p in keep:
        if not p.endswith(".import"):
            continue
        try:
            with open(os.path.join(ROOT, p), "r", errors="replace") as f:
                m = re.search(r'^path="res://(.+?)"', f.read(), re.M)
        except OSError:
            continue
        if not m:
            continue
        stex = m.group(1)
        full = os.path.join(ROOT, stex)
        if stex in keep or stex in carried or not os.path.exists(full):
            continue
        if os.path.getsize(full) > MAX_FILE:
            skipped.append((stex, "too big (%d B)" % os.path.getsize(full)))
            continue
        carried.append(stex)
    if carried:
        keep = keep + carried

    print("base %s -> HEAD %s: %d files changed, %d in the patch" % (a.base[:7], head, len(paths), len(keep)))
    for p, why in skipped:
        print("  skipped %-52s %s" % (p, why))

    outdir = os.path.join(ROOT, a.out)
    os.makedirs(outdir, exist_ok=True)
    name = a.name or ("overdrive-patch-%s.pck" % head)
    out = os.path.join(outdir, name)
    if os.path.exists(out):
        os.remove(out)
    lst = "/tmp/patch_files_%s.txt" % head
    with open(lst, "w") as f:
        f.write("\n".join(keep) + "\n")

    r = subprocess.run(["xvfb-run", "-a", GODOT, "--path", ROOT, "-s", "tools/make_patch.gd",
                        "--", lst, out], cwd=ROOT, capture_output=True, text=True, timeout=300)
    if r.returncode != 0 or not os.path.exists(out):
        sys.exit("pack failed (%d):\n%s\n%s" % (r.returncode, r.stdout[-3000:], r.stderr[-3000:]))

    entries = read_pck(out)
    inside = {e[0].lstrip("/").replace("res://", "") for e in entries}
    missing = [p for p in keep if p not in inside]
    size = os.path.getsize(out)
    print("pck %s: %d files, %d bytes (%.1f KB)" % (name, len(entries), size, size / 1024.0))
    for n, s in sorted(entries):
        print("  %8d  %s" % (s, n))
    if missing:
        print("WARNING: %d chosen files are not in the pck:" % len(missing))
        for p in missing:
            print("  " + p)
        sys.exit(2)
    if size > 8 * 1024 * 1024:
        print("WARNING: patch is larger than 8 MB - check that no art slipped in")
    print("OK")


if __name__ == "__main__":
    main()
