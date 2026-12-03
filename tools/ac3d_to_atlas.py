#!/usr/bin/env python3
"""Convert an AC3D (.ac) Speed Dreams track into chunked OBJs with texture atlases.

Same parsing and chunk merge as ac3d_to_obj.py, but packs every non-tiling texture
into 1024x1024 atlas pages (separate streams for opaque and alpha-cutout), so each
chunk ends up with a handful of surfaces instead of dozens. Tiling textures (ground,
barriers) stay standalone with repeat on and are downscaled to power-of-two caps.

Usage: ac3d_to_atlas.py <in.ac> <tex_src_dir> <out_dir> [chunk_m=300] [collide_prefixes_csv]

When collide_prefixes_csv is given, triangles whose texture stem starts with one of
those prefixes are also written to col_<chunk>.obj (positions only, no materials);
the track builder turns those into the trimesh physics body.

Writes <out_dir>/chunk_<ix>_<iz>.obj, <out_dir>/tex/*.png (atlases + standalone)
and <out_dir>/manifest.json:
  materials: mtl_name -> {tex, alpha, repeat, color?}
"""
import sys, os, json, math, collections
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ac3d_to_obj import parse, walk
from PIL import Image

PAGE = 1024
GUT = 8

def pot(n):
    p = 16
    while p * 2 <= n:
        p *= 2
    return p


import numpy as _np

# --- texture retune -------------------------------------------------------
# Applied to every source image before atlasing. Three problems showed up in the
# renders of the converted circuits and all three are cheapest to fix here, once,
# than in a shader that has to stay GLES2-safe:
#   1. oversaturated greens (Cheste "verde", Braga "aa-grass") read as neon turf
#   2. near-black textures (spectator blocks) turn into silhouettes at distance
#   3. run-off, kerb and tirewall textures are flat colour bands at glancing angles
GREEN_STEMS = ("grass", "verde", "hierba", "tree", "hierb", "arbor")
BAND_STEMS = ("curb", "piano", "tirewall", "barrier", "gravel", "runoff", "sand", "dirt")

def retune(img, stem):
    a = _np.asarray(img).astype(_np.float32)
    if a.ndim != 3 or a.shape[2] < 3:
        return img
    rgb = a[..., :3].copy()
    alpha = a[..., 3:4]
    lum = 0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = (mx - mn) / _np.maximum(mx, 1.0)
    green_dom = (rgb[..., 1] >= mx - 1.0) & (sat > 0.32)
    if bool(green_dom.any()):
        lum3 = lum[..., None]
        rgb = _np.where(green_dom[..., None], rgb * 0.42 + lum3 * 0.58, rgb)
    if any(k in stem.lower() for k in GREEN_STEMS):
        lum3 = lum[..., None]
        rgb = rgb * 0.74 + lum3 * 0.26
    mean_lum = float(lum.mean()) if lum.size else 255.0
    if mean_lum < 42.0:
        rgb = 14.0 + rgb * (241.0 / 255.0) * 1.18
    if any(k in stem.lower() for k in BAND_STEMS):
        mean = rgb.reshape(-1, 3).mean(axis=0)
        rgb = rgb * 0.55 + mean * 0.45
    out = _np.concatenate([_np.clip(rgb, 0, 255), alpha], axis=2).astype(_np.uint8)
    return Image.fromarray(out, "RGBA")

def cap_for(tris, tiling):
    if tiling:
        return 512 if tris >= 6000 else 256
    if tris >= 3000:
        return 256
    if tris >= 800:
        return 128
    return 64

def has_alpha(img):
    if img.mode in ("RGBA", "LA", "PA"):
        a = img.getchannel("A").getextrema()
        return a[0] < 250
    return False

class Packer:
    def __init__(self):
        self.x = GUT
        self.y = GUT
        self.row_h = 0
        self.page = 0
        self.pages = []  # list of PIL images, created lazily by owner
    def place(self, w, h):
        if self.x + w + GUT > PAGE:
            self.x = GUT
            self.y += self.row_h + GUT
            self.row_h = 0
        if self.y + h + GUT > PAGE:
            self.page += 1
            self.x = GUT
            self.y = GUT
            self.row_h = 0
        r = (self.page, self.x, self.y)
        self.x += w + GUT
        self.row_h = max(self.row_h, h)
        return r

def main():
    src, texdir, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
    chunk = float(sys.argv[4]) if len(sys.argv) > 4 else 300.0
    col_prefixes = sys.argv[5].split(",") if len(sys.argv) > 5 else []
    mesh_dir = outdir
    tex_out = os.path.join(outdir, "tex")
    os.makedirs(mesh_dir, exist_ok=True)
    os.makedirs(tex_out, exist_ok=True)

    root = parse(src)
    polys = []
    walk(root, polys)

    def clip_tri(pts, depth=0):
        """Speed Dreams surfaces are all triangles. A triangle whose uv span crosses more
        than one texture tile cannot sit in an atlas rect, so clip it in uv space at integer
        u/v lines; each piece then samples exactly one tile (repeat makes the shift a no-op)
        and can be atlased. Position and uv interpolate linearly, so clipping is exact."""
        if len(pts) != 3:
            return [pts]
        us = [q[3] for q in pts]; vs = [q[4] for q in pts]
        su = max(us) - min(us); sv = max(vs) - min(vs)
        if su <= 1.001 and sv <= 1.001:
            return [pts]
        if su > 3.0 or sv > 3.0:
            return [pts]      # wide tiling surfaces stay standalone
        if depth > 7:
            return [pts]
        axis = 3 if su >= sv else 4
        vals = us if axis == 3 else vs
        cut = float(math.ceil(min(vals) + 1e-6))
        if cut >= max(vals) - 1e-6:
            cut = float(math.floor(max(vals) - 1e-6))
        below = []; above = []
        for i in range(3):
            a = pts[i]; b = pts[(i + 1) % 3]
            da = a[axis] - cut; db = b[axis] - cut
            if da <= 0:
                below.append(a)
            if da >= 0:
                above.append(a)
            if (da < 0 < db) or (db < 0 < da):
                t_ = da / (da - db)
                m = tuple(a[k] + (b[k] - a[k]) * t_ for k in range(5))
                below.append(m); above.append(m)
        out = []
        for piece in (below, above):
            if len(piece) == 3:
                out.extend(clip_tri(piece, depth + 1))
            elif len(piece) > 3:
                for i in range(1, len(piece) - 1):
                    out.extend(clip_tri([piece[0], piece[i], piece[i + 1]], depth + 1))
        return out if out else [pts]

    # pass 1: triangle soup per material key + uv range per texture stem
    mats = collections.defaultdict(list)          # key -> list of (tri_pts, two_sided); pts=(x,y,z,u,v)
    uv_range = {}
    tris_of = collections.Counter()
    for o in polys:
        lx, ly, lz = o["wloc"]
        stem = os.path.splitext(o["tex"])[0] if o["tex"] else "untextured"
        for flags, refs in o["surfs"]:
            if len(refs) < 3:
                continue
            two = bool(flags & 0x20)
            pts = []
            for vi, u, v in refs:
                x, y, z = o["verts"][vi]
                # AC3D texture v runs bottom-up (OpenGL); Godot samples v top-down.
                # Flipping here fixes both atlas rects and standalone texture orientation.
                pts.append((x + lx, y + ly, z + lz, u, 1.0 - v))
            key = stem + ("__2s" if two else "")
            pieces = clip_tri(pts)
            for piece in pieces:
                for i in range(1, len(piece) - 1):
                    mats[key].append((piece[0], piece[i], piece[i + 1]))
                    tris_of[stem] += 1
            r = uv_range.get(stem)
            us = [p[3] for p in pts]; vs = [p[4] for p in pts]
            lo_u, hi_u, lo_v, hi_v = min(us), max(us), min(vs), max(vs)
            if r is None:
                uv_range[stem] = [lo_u, hi_u, lo_v, hi_v]
            else:
                r[0] = min(r[0], lo_u); r[1] = max(r[1], hi_u)
                r[2] = min(r[2], lo_v); r[3] = max(r[3], hi_v)

    # pass 2: classify stems
    info = {}  # stem -> dict(kind, alpha, img, w, h, rect, page_stream, color)
    for stem in tris_of:
        path = None
        for ext in (".png", ".jpg", ".jpeg", ".bmp", ".tga"):
            p = os.path.join(texdir, stem + ext)
            if os.path.exists(p):
                path = p
                break
        if path is None:
            info[stem] = {"kind": "color", "color": [0.55, 0.55, 0.58]}
            continue
        img = retune(Image.open(path).convert("RGBA"), stem)
        alpha = has_alpha(img)
        # big-coverage surfaces (road, grass, fencing) are viewed at glancing angles for
        # hundreds of metres; in an atlas their mips blend into the padding and they go
        # grey/black. They stay standalone tiling textures instead.
        force_single = tris_of[stem] >= 2000 or stem.startswith(
            ("spa-asphalt", "spa-asph", "spa-Road-Pit", "pitlane", "tarmac", "spa-curb",
             "spa-gravel", "spa-grass", "grass", "concrete", "spa-concrete",
             "spa-tirewall", "spa-barrier", "chm-metal",
             # Braga (Vasco Sameiro) stems
             "aa-road", "aa-grass", "asphalt-finish", "tr-curb", "tr-barrier",
             "tr-concrete", "az-wall-fence",
             # Dijon-Prenois stems
             "tr-road1", "tr-grass6", "tr-dirt", "tr-sand", "tr-tirewall",
             "tr-wall", "tr-bar-gr", "tarmac-wall", "barr1", "di-asphalt",
             "di-aphalt", "di-grass",
             # Fuente Alamo stems
             "fa-asphalt", "fa-curb", "fa-grass", "fa-gravel", "fa-road1",
             "fa-tarmac-wall", "fa-tirewall",
             # Cheste (Ricardo Tormo) stems
             "asfalto", "hierba", "arena", "piano-", "grvlred", "pared-",
             "guardarrail", "valla", "verde", "mel-road",
             "ja-asphalt", "ja-grass", "ja-curb", "ja-gravel", "tr-bar"))
        cap = cap_for(tris_of[stem], False)
        w = min(pot(img.size[0]), cap)
        h = min(pot(img.size[1]), cap)
        # big-coverage textures get more texels when they end up standalone
        caps = min(pot(img.size[0]), cap_for(tris_of[stem], True))
        caph = min(pot(img.size[1]), cap_for(tris_of[stem], True))
        info[stem] = {"kind": "atlas", "alpha": alpha, "force_single": force_single,
                      "img": img.resize((w, h), Image.LANCZOS), "w": w, "h": h,
                      "img_single": img.resize((caps, caph), Image.LANCZOS), "ws": caps, "hs": caph}

    # pass 3: pack atlases (separate opaque / alpha streams)
    packers = {False: Packer(), True: Packer()}
    pages_img = {False: [], True: []}
    def page_image(stream, idx):
        # opaque pages are filled with a neutral mid grey: mipmaps average across the
        # whole page, and transparent-black padding turns big surfaces black at distance
        bg = (0, 0, 0, 0) if stream else (100, 100, 100, 255)
        while len(pages_img[stream]) <= idx:
            pages_img[stream].append(Image.new("RGBA", (PAGE, PAGE), bg))
        return pages_img[stream][idx]
    for stem, d in sorted(info.items()):
        if d["kind"] != "atlas":
            continue
        pk = packers[d["alpha"]]
        pg, rx, ry = pk.place(d["w"], d["h"])
        pim = page_image(d["alpha"], pg)
        pim.paste(d["img"], (rx, ry))
        # extrude edges into the gutter to fight mip bleeding
        w, h = d["w"], d["h"]
        g = GUT
        pim.paste(d["img"].crop((0, 0, 1, h)).resize((g, h)), (rx - g, ry))
        pim.paste(d["img"].crop((w - 1, 0, w, h)).resize((g, h)), (rx + w, ry))
        pim.paste(d["img"].crop((0, 0, w, 1)).resize((w, g)), (rx, ry - g))
        pim.paste(d["img"].crop((0, h - 1, w, h)).resize((w, g)), (rx, ry + h))
        for cx, cy, px_, py_ in ((rx - g, ry - g, 0, 0), (rx + w, ry - g, w - 1, 0),
                                 (rx - g, ry + h, 0, h - 1), (rx + w, ry + h, w - 1, h - 1)):
            pim.paste(d["img"].crop((px_, py_, px_ + 1, py_ + 1)).resize((g, g)), (cx, cy))
        d["rect"] = (pg, rx, ry)

    json.dump({k: {"rect": d.get("rect"), "alpha": d.get("alpha"), "kind": d["kind"],
                   "w": d.get("w"), "h": d.get("h"), "tris": tris_of[k]}
               for k, d in info.items()},
              open(os.path.join(outdir, "rects.json"), "w"), indent=1)

    # pass 4: write textures
    tex_files = {}  # stem -> filename (for singles)
    for stream in (False, True):
        for idx, pim in enumerate(pages_img[stream]):
            name = "atlas_%s%d.png" % ("a" if stream else "o", idx)
            pim.save(os.path.join(tex_out, name))
    # per-triangle decision: a triangle whose uv span fits [0,1] after an integer
    # shift atlases fine even when its texture is used with repeat elsewhere
    def tri_atlasable(tri):
        us = [p[3] for p in tri]; vs = [p[4] for p in tri]
        su = max(us) - min(us); sv = max(vs) - min(vs)
        return su <= 1.001 and sv <= 1.001
    for stem, d in info.items():
        if d["kind"] == "atlas":
            for two in (False, True):
                key = stem + ("__2s" if two else "")
                if d.get("force_single") or any(not tri_atlasable(t) for t in mats.get(key, [])):
                    d["needs_single"] = True
            if d.get("needs_single"):
                name = "t_%s.png" % stem
                d["img_single"].save(os.path.join(tex_out, name))
                tex_files[stem] = name

    # pass 5: write chunks with remapped uvs
    def mtl_name(stem, two):
        d = info[stem]
        suf = "__2s" if two else ""
        if d["kind"] == "color":
            return "color" + suf
        if d["kind"] == "single":
            return "t_" + stem + suf
        pg = d["rect"][0]
        return ("atlas_a%d" if d["alpha"] else "atlas_o%d") % pg + suf

    chunks = collections.defaultdict(lambda: collections.defaultdict(list))
    col_chunks = collections.defaultdict(list)
    for key, tris in mats.items():
        two = key.endswith("__2s")
        stem = key[:-4] if two else key
        d = info[stem]
        for a, b, c in tris:
            name = mtl_name(stem, two)
            if d["kind"] == "atlas" and not d.get("force_single") and tri_atlasable((a, b, c)):
                pg, rx, ry = d["rect"]
                w, h = d["w"], d["h"]
                du = math.floor(min(a[3], b[3], c[3]))
                dv = math.floor(min(a[4], b[4], c[4]))
                def remap(p):
                    u = (rx + 0.5 + (p[3] - du) * (w - 1.0)) / PAGE
                    v = (ry + 0.5 + (p[4] - dv) * (h - 1.0)) / PAGE
                    return (p[0], p[1], p[2], u, v)
                a, b, c = remap(a), remap(b), remap(c)
            elif d["kind"] == "atlas":
                name = "t_" + stem + ("__2s" if two else "")
            cx = (a[0] + b[0] + c[0]) / 3.0; cz = (a[2] + b[2] + c[2]) / 3.0
            ck = (int(math.floor(cx / chunk)), int(math.floor(cz / chunk)))
            chunks[ck][name].append((a, b, c))
            if col_prefixes and any(stem.startswith(px) for px in col_prefixes):
                col_chunks[ck].append((a, b, c))

    manifest = {"chunk_m": chunk, "tris": 0, "chunks": [], "materials": {}}
    for stem, d in info.items():
        for two in (False, True):
            key = stem + ("__2s" if two else "")
            if key not in mats:
                continue
            name = mtl_name(stem, two)
            if d["kind"] == "color":
                manifest["materials"][name] = {"kind": "color", "color": d["color"]}
                continue
            if d.get("needs_single"):
                manifest["materials"]["t_" + stem + ("__2s" if two else "")] = {
                    "kind": "single", "tex": tex_files[stem], "alpha": d["alpha"], "repeat": True}
            if "rect" in d:
                pg = d["rect"][0]
                manifest["materials"][name] = {"kind": "atlas",
                                               "tex": "atlas_%s%d.png" % ("a" if d["alpha"] else "o", pg),
                                               "alpha": d["alpha"], "repeat": False}
    for (ix, iz), mm in sorted(chunks.items()):
        name = "chunk_%d_%d" % (ix, iz)
        lines = ["# generated by tools/ac3d_to_atlas.py (CC-BY-4.0 Speed Dreams track, see CREDITS.md)"]
        vbase = 1; nbase = 1; tcount = 0
        for mat, tris in sorted(mm.items()):
            lines.append("g %s" % mat); lines.append("usemtl %s" % mat)
            for a, b, c in tris:
                e1 = (b[0]-a[0], b[1]-a[1], b[2]-a[2]); e2 = (c[0]-a[0], c[1]-a[1], c[2]-a[2])
                n = (e1[1]*e2[2]-e1[2]*e2[1], e1[2]*e2[0]-e1[0]*e2[2], e1[0]*e2[1]-e1[1]*e2[0])
                ln = math.sqrt(n[0]**2+n[1]**2+n[2]**2) or 1.0
                lines.append("vn %.4f %.4f %.4f" % (n[0]/ln, n[1]/ln, n[2]/ln))
                for p in (a, b, c):
                    lines.append("v %.3f %.3f %.3f" % (p[0], p[1], p[2]))
                    lines.append("vt %.4f %.4f" % (p[3], p[4]))
                lines.append("f " + " ".join("%d/%d/%d" % (vbase+i, vbase+i, nbase) for i in range(3)))
                vbase += 3; nbase += 1; tcount += 1
        open(os.path.join(mesh_dir, name + ".obj"), "w").write("\n".join(lines) + "\n")
        manifest["chunks"].append({"name": name, "ix": ix, "iz": iz, "tris": tcount, "materials": len(mm)})
        manifest["tris"] += tcount
        ct = col_chunks.get((ix, iz))
        if ct:
            cl_lines = ["# collision only"]
            vb = 1
            for a, b, c in ct:
                for p_ in (a, b, c):
                    cl_lines.append("v %.3f %.3f %.3f" % (p_[0], p_[1], p_[2]))
                cl_lines.append("f %d %d %d" % (vb, vb + 1, vb + 2))
                vb += 3
            open(os.path.join(mesh_dir, "col_%d_%d.obj" % (ix, iz)), "w").write("\n".join(cl_lines) + "\n")
    json.dump(manifest, open(os.path.join(mesh_dir, "manifest.json"), "w"), indent=1)
    nsingle = sum(1 for d in info.values() if d.get("needs_single"))
    natlas = sum(1 for d in info.values() if d["kind"] == "atlas" and "rect" in d)
    print("objects=%d tris=%d chunks=%d | atlas-stems=%d singles=%d pages opaque=%d alpha=%d" % (
        len(polys), manifest["tris"], len(manifest["chunks"]), natlas, nsingle,
        len(pages_img[False]), len(pages_img[True])))

if __name__ == "__main__":
    main()
