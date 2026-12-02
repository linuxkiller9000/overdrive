#!/usr/bin/env python3
"""Measure wheel centres and body box from each car glb (grid tier) and write them into the .tres."""
import sys, glob, os, re, json, numpy as np, trimesh
res = {}
for glb in sorted(glob.glob('cars_*/*/*.glb')):
    if glb.endswith('_hi.glb'): continue
    cid = os.path.basename(glb)[:-4]
    sc = trimesh.load(glb, force='scene')
    v = np.vstack([g.vertices for g in sc.geometry.values()])
    # glb nodes may carry transforms; bake
    v = np.vstack([ (g.copy().apply_transform(sc.graph.get(n)[0]) if False else g).vertices for n,g in sc.geometry.items()]) if False else trimesh.util.concatenate(sc.dump()).vertices
    zmin, zmax = v[:,2].min(), v[:,2].max(); L = zmax - zmin
    low = v[v[:,1] < 0.10]
    out = {}
    for key, lo, hi in (('f', 0.14, 0.34), ('r', 0.66, 0.86)):
        z0, z1 = zmin + lo*L, zmin + hi*L
        m = low[(low[:,2] > z0) & (low[:,2] < z1)]
        if len(m) < 8: out[key] = None; continue
        out[key] = (float(np.median(np.abs(m[:,0]))), float(np.median(m[:,2])))
    # tyre radius from the tallest point of vertices within 0.25 of the wheel centre in x,z (wheel arch geometry bounds it, so clamp)
    out['box'] = (float(v[:,0].max()-v[:,0].min()), float(v[:,1].max()), float(L), float((zmax+zmin)/2))
    res[cid] = (glb, out)
    print(cid, {k:(None if x is None else [round(t,2) for t in x]) for k,x in out.items()})
json.dump(res, open('/tmp/car_measure.json','w'))
