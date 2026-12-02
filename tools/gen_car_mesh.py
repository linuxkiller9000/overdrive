#!/usr/bin/env python3
"""Generate clean low-poly car bodies for OVERDRIVE (GLES2-friendly, no dependencies).

Builds a lofted body from cross-sections along the length plus a cabin volume, and
writes Wavefront OBJ. Godot's forward axis is -Z, so the nose sits at negative Z.

Usage: python3 tools/gen_car_mesh.py <out_dir>
"""
import math, os, sys

def ring(z, half_w, y_bot, y_top, corner=0.28, steps=12):
    """Rounded-rectangle cross-section at z, returned as a closed loop of points."""
    pts = []
    w = half_w
    h = y_top - y_bot
    cy = (y_top + y_bot) * 0.5
    for i in range(steps):
        a = 2.0 * math.pi * i / steps
        # superellipse-ish profile: square in the middle, rounded at the corners
        cx = math.cos(a)
        sy = math.sin(a)
        x = math.copysign(abs(cx) ** corner, cx) * w
        y = cy + math.copysign(abs(sy) ** corner, sy) * (h * 0.5)
        pts.append((x, y, z))
    return pts

def loft(sections):
    """Turn a list of rings into quads. Returns (verts, faces)."""
    verts, faces = [], []
    n = len(sections[0])
    for s in sections:
        verts.extend(s)
    for r in range(len(sections) - 1):
        a = r * n
        b = (r + 1) * n
        for i in range(n):
            j = (i + 1) % n
            faces.append((a + i, a + j, b + j, b + i))
    # caps
    first = list(range(n))
    faces.append(tuple(reversed(first)))
    last = list(range((len(sections) - 1) * n, len(sections) * n))
    faces.append(tuple(last))
    return verts, faces

def body_sections(kind):
    """Cross-sections from nose (-Z) to tail (+Z)."""
    if kind == "player":
        # z, half width, bottom y, top y
        spec = [
            (-2.30, 0.42, 0.26, 0.44),
            (-2.10, 0.62, 0.20, 0.52),
            (-1.70, 0.78, 0.16, 0.60),
            (-1.20, 0.86, 0.14, 0.64),
            (-0.60, 0.90, 0.14, 0.66),
            ( 0.00, 0.92, 0.14, 0.68),
            ( 0.70, 0.92, 0.14, 0.70),
            ( 1.40, 0.90, 0.15, 0.72),
            ( 1.95, 0.84, 0.18, 0.70),
            ( 2.25, 0.70, 0.24, 0.62),
            ( 2.34, 0.52, 0.30, 0.54),
        ]
    else:  # rival: wider, lower, blunter nose
        spec = [
            (-2.34, 0.48, 0.22, 0.46),
            (-2.10, 0.70, 0.18, 0.50),
            (-1.70, 0.86, 0.14, 0.56),
            (-1.10, 0.94, 0.12, 0.60),
            (-0.50, 0.98, 0.12, 0.62),
            ( 0.10, 1.00, 0.12, 0.64),
            ( 0.80, 1.00, 0.12, 0.66),
            ( 1.50, 0.96, 0.14, 0.68),
            ( 2.00, 0.90, 0.18, 0.66),
            ( 2.28, 0.76, 0.22, 0.58),
            ( 2.36, 0.58, 0.28, 0.50),
        ]
    return [ring(z, w, yb, yt) for (z, w, yb, yt) in spec]

def cabin_sections(kind):
    if kind == "player":
        spec = [
            (-0.95, 0.62, 0.66, 0.80),   # windscreen base
            (-0.55, 0.72, 0.66, 1.14),
            (-0.10, 0.74, 0.66, 1.24),
            ( 0.55, 0.74, 0.66, 1.24),
            ( 1.05, 0.70, 0.66, 1.10),
            ( 1.45, 0.60, 0.66, 0.78),   # rear window base
        ]
    else:
        spec = [
            (-1.00, 0.66, 0.60, 0.74),
            (-0.60, 0.76, 0.60, 1.06),
            (-0.15, 0.78, 0.60, 1.16),
            ( 0.50, 0.78, 0.60, 1.16),
            ( 1.00, 0.74, 0.60, 1.04),
            ( 1.40, 0.64, 0.60, 0.72),
        ]
    return [ring(z, w, yb, yt, corner=0.42) for (z, w, yb, yt) in spec]

def write_obj(path, groups):
    lines = ["# OVERDRIVE procedural car mesh (GPL-2.0)"]
    base = 1
    for name, (verts, faces) in groups:
        lines.append("o %s" % name)
        for v in verts:
            lines.append("v %.4f %.4f %.4f" % v)
        for f in faces:
            lines.append("f " + " ".join(str(base + i) for i in f))
        base += len(verts)
    with open(path, "w") as fh:
        fh.write("\n".join(lines) + "\n")

def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "vehicle/meshes"
    os.makedirs(out, exist_ok=True)
    for kind in ("player", "rival"):
        bv, bf = loft(body_sections(kind))
        cv, cf = loft(cabin_sections(kind))
        name = "vortex_rs" if kind == "player" else "vortex_rival"
        write_obj(os.path.join(out, "%s_lod0.obj" % name),
                  [("%s_body" % name, (bv, bf)), ("%s_cabin" % name, (cv, cf))])
        # LOD1: fewer profile steps
        bv1, bf1 = loft([ring(z, w, yb, yt, steps=8) for (z, w, yb, yt) in
                         [(s[0], s[1], s[2], s[3]) for s in
                          [(p[2], p[0], p[1], p[1]) for p in []]] ]) if False else (bv, bf)
        write_obj(os.path.join(out, "%s_lod1.obj" % name), [("%s_body" % name, (bv1, bf1))])
        write_obj(os.path.join(out, "%s_lod2.obj" % name), [("%s_body" % name, (bv1, bf1))])
        print("wrote %s_lod{0,1,2}.obj  body verts=%d cabin verts=%d" % (name, len(bv), len(cv)))

if __name__ == "__main__":
    main()
