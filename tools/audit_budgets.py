#!/usr/bin/env python3
"""Static GLES2, light-count, roster, and route budget auditor for OVERDRIVE."""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
errors = []

# 1. Verify project.godot keeps GLES2 default + fallback
proj = (ROOT / "project.godot").read_text(encoding="utf-8")
if 'quality/driver/driver_name="GLES2"' not in proj:
    errors.append("project.godot must keep driver_name=GLES2 as default")
if 'quality/driver/fallback_to_gles2=true' not in proj:
    errors.append("project.godot must keep fallback_to_gles2=true")

# 2. Verify zero forbidden GLES3-only tokens in shaders
forbidden = ["textureSize(", "GIProbe", "SSR", "SSAO"]
for sh in sorted(ROOT.rglob("*.shader")):
    txt = sh.read_text(encoding="utf-8")
    for tok in forbidden:
        if tok in txt:
            errors.append(f"Forbidden token {tok} in {sh.relative_to(ROOT)}")

# 3. Verify track real-time light counts <= 2 per track scene
for tscn in sorted((ROOT / "tracks").rglob("*.tscn")):
    txt = tscn.read_text(encoding="utf-8")
    lights = len(re.findall(r'type="(DirectionalLight|OmniLight|SpotLight)"', txt))
    if lights > 2:
        errors.append(f"{tscn.relative_to(ROOT)} has {lights} real-time lights (max 2 for GLES2)")

# 4. Verify >= 30 cars and >= 3 routes across all 6 environments
cars = list((ROOT / "data/cars").glob("*.tres"))
tracks = list((ROOT / "data/tracks").glob("*.tres"))
if len(cars) < 30:
    errors.append(f"Expected >= 30 cars, found {len(cars)}")
if len(tracks) < 18:
    errors.append(f"Expected >= 18 routes (6 envs x 3+ routes), found {len(tracks)}")

print(f"[audit_budgets] Cars: {len(cars)} | Track routes: {len(tracks)} | Shaders: {len(list(ROOT.rglob('*.shader')))}")
if errors:
    for e in errors:
        print("FAIL:", e)
    sys.exit(1)
print("[audit_budgets] ALL STATIC BUDGET & GLES2 CHECKS PASSED.")
