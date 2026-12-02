#!/usr/bin/env python3
"""Car glb preprocessor: bake transforms, merge per material, decimate, shrink textures, report orientation.
usage: car_prep.py in.glb out.glb [--tris N] [--tex 1024] [--length 4.5]
Output: Y-up, centred on x/z, wheels bottom at y=0, length along Z scaled to --length (front/back sign is NOT detected)."""
import sys, io, argparse, numpy as np, trimesh
from PIL import Image
import meshoptimizer as mo

ap = argparse.ArgumentParser()
ap.add_argument('src'); ap.add_argument('dst')
ap.add_argument('--tris', type=int, default=60000)
ap.add_argument('--tex', type=int, default=1024)
ap.add_argument('--length', type=float, default=4.5)
ap.add_argument('--flip', action='store_true', help='rotate 180 deg about Y (front faces -Z in Godot)')
a = ap.parse_args()

scene = trimesh.load(a.src, force='scene')
seen = {}
def shrink(im):
    if id(im) in seen: return seen[id(im)]
    if max(im.size) > a.tex:
        r = a.tex / max(im.size)
        im2 = im.resize((max(1, int(im.size[0] * r)), max(1, int(im.size[1] * r))), Image.BILINEAR)
    else:
        im2 = im
    seen[id(im)] = im2
    return im2
for g in scene.geometry.values():
    mat = getattr(g.visual, 'material', None)
    if mat is not None and getattr(mat, 'baseColorTexture', None) is not None:
        mat.baseColorTexture = shrink(mat.baseColorTexture)
    if mat is not None:
        for nm in ('normalTexture','occlusionTexture','emissiveTexture','metallicRoughnessTexture'):
            if hasattr(mat, nm): setattr(mat, nm, None)
meshes = scene.dump(concatenate=False)
groups = {}
for m in meshes:
    mat = getattr(m.visual, 'material', None)
    img = getattr(mat, 'baseColorTexture', None) if mat is not None else None
    fac = tuple(getattr(mat, 'baseColorFactor', None) if (mat is not None and getattr(mat, 'baseColorFactor', None) is not None) else (200, 200, 200, 255))
    key = (getattr(mat, 'name', None), fac if img is None else None)
    uv = getattr(m.visual, 'uv', None)
    if uv is None or len(uv) != len(m.vertices):
        uv = np.zeros((len(m.vertices), 2))
    g = groups.setdefault(key, {'v': [], 'f': [], 'uv': [], 'img': img, 'fac': fac, 'n': 0})
    g['v'].append(np.asarray(m.vertices, dtype=np.float64))
    g['f'].append(np.asarray(m.faces) + g['n'])
    g['uv'].append(np.asarray(uv, dtype=np.float64))
    g['n'] += len(m.vertices)

allv = np.concatenate([np.concatenate(g['v']) for g in groups.values()])
mn, mx = allv.min(0), allv.max(0)
ext = mx - mn
# up axis guess: scene is glTF so Y-up by spec; flag suspicious ones
up = 1
horiz = [0, 2]
length_axis = horiz[int(np.argmax(ext[horiz]))]
width_axis = 2 if length_axis == 0 else 0
scale = a.length / ext[length_axis]
# tyre contact line: tiny stray geometry (underbody bits) sits below the tyres on many models, so use a low quantile, not the min
yq = float(np.quantile((allv[:, 1] - mn[1]) * scale, 0.002))
total_in = sum(len(np.concatenate(g['f'])) for g in groups.values())
report = {'src': a.src.split('/')[-1], 'groups': len(groups), 'meshes': len(meshes), 'tris_in': total_in,
          'extents_in': [round(float(x), 3) for x in ext], 'length_axis': 'xyz'[length_axis], 'scale': float(scale)}

out_scene = trimesh.Scene()
tris_out = 0
for k, g in enumerate(groups.values()):
    v = np.concatenate(g['v']); f = np.concatenate(g['f']).astype(np.uint32); uv = np.concatenate(g['uv'])
    share = len(f) / total_in
    target = max(300, int(a.tris * share)) * 3
    if len(f) * 3 > target:
        verts32 = np.ascontiguousarray(v, dtype=np.float32)
        attr = np.ascontiguousarray(uv, dtype=np.float32)
        dest = np.zeros(len(f) * 3, dtype=np.uint32)
        try:
            n = mo.simplify_with_attributes(dest, f.reshape(-1), verts32, attr, np.array([0.5, 0.5], dtype=np.float32),
                                            vertex_attributes_stride=8, target_index_count=target, target_error=0.02)
        except Exception:
            n = mo.simplify(dest, f.reshape(-1), verts32, target_index_count=target, target_error=0.02)
        f = dest[:n].reshape(-1, 3)
    # normalise: centre x/z, bottom to y=0, scale
    cen = (mn + mx) / 2
    vv = (v - np.array([cen[0], mn[1], cen[2]])) * scale
    # rotate so length is along Z
    if length_axis == 0:
        vv = vv[:, [2, 1, 0]] * np.array([1, 1, -1])  # swap x/z, keep right-handed via sign flip
    vv[:, 1] -= yq
    if a.flip:
        vv = vv * np.array([-1, 1, -1])
    used = np.unique(f)
    remap = -np.ones(len(vv), dtype=np.int64); remap[used] = np.arange(len(used))
    mesh = trimesh.Trimesh(vertices=vv[used], faces=remap[f], process=False)
    img = g['img']
    if img is not None:
        im = img.convert('RGB') if img.mode not in ('RGB', 'RGBA') else img
        if max(im.size) > a.tex:
            r = a.tex / max(im.size)
            im = im.resize((max(1, int(im.size[0] * r)), max(1, int(im.size[1] * r))), Image.LANCZOS)
        mat = trimesh.visual.material.PBRMaterial(baseColorTexture=im, metallicFactor=0.0, roughnessFactor=0.6)
    else:
        mat = trimesh.visual.material.PBRMaterial(baseColorFactor=g['fac'], metallicFactor=0.0, roughnessFactor=0.6)
    mesh.visual = trimesh.visual.TextureVisuals(uv=uv[used], material=mat)
    out_scene.add_geometry(mesh, geom_name='m%d' % k)
    tris_out += len(f)
out_scene.export(a.dst)
report.update({'tris_out': tris_out, 'groups_out': len(groups)})
print(report)
