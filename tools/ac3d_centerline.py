#!/usr/bin/env python3
"""Extract the racing centreline from a Speed Dreams track mesh (jarama-trk-src.ac).
tkMn<k> objects hold the main road surface as vertex pairs (left, right) in driving order.
Writes JSON {points:[[x,y,z],...], widths:[...], length, closed_gap}. Stdlib only."""
import sys, re, json, math
src, out = sys.argv[1], sys.argv[2]
lines = open(src, errors="ignore").read().split("\n")
objs = {}; i = 0
while i < len(lines):
    m = re.match(r'name "tkMn(\d+)"', lines[i])
    if m:
        k = int(m.group(1)); j = i
        while not lines[j].startswith("numvert"): j += 1
        n = int(lines[j].split()[1])
        vs = [tuple(float(x) for x in lines[j+1+a].split()[:3]) for a in range(n)]
        objs[k] = vs; i = j + n
    i += 1
pts = []; wid = []
for k in sorted(objs):
    vs = objs[k]
    for a in range(0, len(vs) - 1, 2):
        l, r = vs[a], vs[a+1]
        c = [(l[q] + r[q]) / 2 for q in range(3)]
        w = math.dist(l, r)
        if pts and math.dist(pts[-1], c) < 0.05: continue
        pts.append(c); wid.append(w)
length = sum(math.dist(pts[a], pts[a+1]) for a in range(len(pts)-1))
gap = math.dist(pts[0], pts[-1])
json.dump({"points": pts, "widths": wid, "length": length, "closed_gap": gap}, open(out, "w"))
print("segments=%d points=%d length=%.1f m gap_end_to_start=%.2f m width min/max=%.2f/%.2f" % (len(objs), len(pts), length, gap, min(wid), max(wid)))
