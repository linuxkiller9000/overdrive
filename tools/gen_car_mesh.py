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
            (-0.30, 0.86, 0.14, 0.67),
            ( 0.00, 0.92, 0.14, 0.68),
            ( 0.35, 0.88, 0.14, 0.69),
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
            (-0.20, 0.94, 0.12, 0.63),
            ( 0.10, 1.00, 0.12, 0.64),
            ( 0.45, 0.96, 0.12, 0.65),
            ( 0.80, 1.00, 0.12, 0.66),
            ( 1.50, 0.96, 0.14, 0.68),
            ( 2.00, 0.90, 0.18, 0.66),
            ( 2.28, 0.76, 0.22, 0.58),
            ( 2.36, 0.58, 0.28, 0.50),
        ]
    return [ring(z, w, yb + 0.20, yt + 0.20, corner=0.40) for (z, w, yb, yt) in spec]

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
    return [ring(z, w, yb + 0.20, yt + 0.20, corner=0.50) for (z, w, yb, yt) in spec]


WHEEL_Z = (-1.42, 1.38)
WHEEL_Y = 0.42
ARCH_R = 0.34

def _arch_tube(side, zc, x_in, x_out, r_inner, r_outer):
    segs = 12
    a0, a1 = -0.10 * math.pi, 1.10 * math.pi
    verts, faces = [], []
    for i in range(segs + 1):
        a = a0 + (a1 - a0) * i / segs
        cy = math.sin(a)
        cz = math.cos(a)
        for r in (r_inner, r_outer):
            y = WHEEL_Y + cy * r
            z = zc + cz * r
            verts.append((side * x_in, y, z))
            verts.append((side * x_out, y, z))
    for i in range(segs):
        b = i * 4
        c = (i + 1) * 4
        # outer face, inner face, top rim, bottom rim
        faces.append((b + 1, b + 3, c + 3, c + 1))
        faces.append((b + 0, c + 0, c + 2, b + 2))
        faces.append((b + 2, c + 2, c + 3, b + 3))
        faces.append((b + 1, c + 1, c + 0, b + 0))
    faces.append((0, 1, 3, 2))
    last = segs * 4
    faces.append((last + 2, last + 3, last + 1, last + 0))
    return verts, faces

def body_half_w(kind, z):
    """Body half width at z, interpolated from the same table the loft uses."""
    spec = [(r[0][2], max(abs(pt[0]) for pt in r)) for r in body_sections(kind)]
    for a, b in zip(spec, spec[1:]):
        if a[0] <= z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return a[1] + (b[1] - a[1]) * t
    return spec[-1][1]

def arch(side, zc, half_w):
    """A fender flare hugging the body side at the wheel, so it never floats off the car."""
    return _arch_tube(side, zc, half_w - 0.03, half_w + 0.07, ARCH_R - 0.035, ARCH_R + 0.035)

def arch_liner(side, zc, half_w):
    """Inner dark wheel arch liner inset in x by 0.12."""
    return _arch_tube(side, zc, half_w - 0.15, half_w - 0.05, ARCH_R - 0.015, ARCH_R + 0.02)

def box(x0, x1, y0, y1, z0, z1):
    v = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
         (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    f = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5),
         (2, 3, 7, 6), (3, 0, 4, 7)]
    return v, f

def merge(parts):
    verts, faces = [], []
    for v, f in parts:
        base = len(verts)
        verts.extend(v)
        for face in f:
            faces.append(tuple(base + i for i in face))
    return verts, faces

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
        hw = 0.90 if kind == "player" else 0.98
        parts = []
        liner_parts = []
        trim_parts = []
        for zc in WHEEL_Z:
            for side in (-1.0, 1.0):
                bw = body_half_w(kind, zc)
                parts.append(arch(side, zc, bw))
                liner_parts.append(arch_liner(side, zc, bw))
        # side skirts between the arches, so the body does not float above the tyres
        for side in (-1.0, 1.0):
            x_in = side * (hw - 0.06)
            x_out = side * (hw + 0.01)
            parts.append(box(min(x_in, x_out), max(x_in, x_out), 0.22, 0.40, -1.02, 1.00))
            # door panel slits
            cx = side * (hw + 0.005)
            for dz in (-0.35, 0.55):
                trim_parts.append(box(cx - 0.005, cx + 0.005, 0.42, 0.76, dz - 0.0075, dz + 0.0075))
        # front splitter and rear diffuser: gives the nose and tail a defined edge
        parts.append(box(-0.66, 0.66, 0.26, 0.38, -2.32, -2.14))
        # front grille and lower intake
        trim_parts.append(box(-0.38, 0.38, 0.30, 0.46, -2.34, -2.30))
        trim_parts.append(box(-0.46, 0.46, 0.22, 0.29, -2.33, -2.28))

        fv, ff = merge(parts)
        lv, lf = merge(liner_parts)
        tv, tf = merge(trim_parts)
        name = "vortex_rs" if kind == "player" else "vortex_rival"
        write_obj(os.path.join(out, "%s_lod0.obj" % name),
                  [("%s_body" % name, (bv, bf)), ("%s_cabin" % name, (cv, cf)),
                   ("%s_flares" % name, (fv, ff)), ("%s_liner" % name, (lv, lf)),
                   ("%s_trim" % name, (tv, tf))])
        bv1, bf1 = (bv, bf)
        write_obj(os.path.join(out, "%s_lod1.obj" % name), [("%s_body" % name, (bv1, bf1))])
        write_obj(os.path.join(out, "%s_lod2.obj" % name), [("%s_body" % name, (bv1, bf1))])
        print("wrote %s_lod{0,1,2}.obj  body=%d cabin=%d flares=%d liner=%d trim=%d" % (
            name, len(bv), len(cv), len(fv), len(lv), len(tv)))

if __name__ == "__main__":
    main()
