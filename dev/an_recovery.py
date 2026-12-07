import sys

seeds = ['20251205', '777', '20260101', '424242']
base = {'20251205': '/tmp/trall.log'}
rec = {}
for s in seeds:
    if s != '20251205':
        base[s] = '/tmp/base_%s.log' % s
    rec[s] = '/tmp/rec_%s.log' % s


def load(f):
    d = {}
    for ln in open(f):
        if '[trace]' not in ln:
            continue
        p = ln.split()
        car = p[2]
        spd = float(p[4])
        pos = p[5].replace('pos(', '').replace(')', '').split(',')
        x = float(pos[0])
        z = float(pos[1])
        r = d.setdefault(car, {'mv': [], 'stop': 0, 'bar': 0, 'max': 0.0, 'prev': None, 'jump': 0.0})
        if spd >= 1.0:
            r['mv'].append(spd)
        if spd < 1.0:
            r['stop'] += 1
        if 'TrackCollision' in ln:
            r['bar'] += 1
        r['max'] = max(r['max'], spd)
        if r['prev'] is not None:
            d2 = ((x - r['prev'][0]) ** 2 + (z - r['prev'][1]) ** 2) ** 0.5
            r['jump'] = max(r['jump'], d2)
        r['prev'] = (x, z)
    return d


B = {s: load(base[s]) for s in seeds}
R = {s: load(rec[s]) for s in seeds}


def tot(D, s, k):
    return sum(v[k] for v in D[s].values())


print("STANDSTILL samples (field)      BARRIER samples (field)")
for s in seeds:
    print("  %-9s %3d -> %3d            %3d -> %3d" % (s, tot(B, s, 'stop'), tot(R, s, 'stop'), tot(B, s, 'bar'), tot(R, s, 'bar')))

print()
print("LARGEST SINGLE-SAMPLE JUMP per car (metres, 5 frames apart) - the visible pop:")
cars = sorted(B[seeds[0]])
for c in cars:
    row = []
    for s in seeds:
        b = B[s].get(c, {'jump': 0})
        r = R[s].get(c, {'jump': 0})
        row.append("%5.1f->%5.1f" % (b['jump'], r['jump']))
    print("  %-14s %s" % (c, " ".join(row)))

print()
print("MOVING-ONLY MEAN delta (after-before), per car per seed:")
for c in cars:
    row = []
    for s in seeds:
        b = B[s].get(c)
        r = R[s].get(c)
        bm = sum(b['mv']) / max(1, len(b['mv'])) if b else 0
        rm = sum(r['mv']) / max(1, len(r['mv'])) if r else 0
        row.append("%+6.1f" % (rm - bm))
    print("  %-14s %s" % (c, " ".join(row)))

print()
print("MAX SPEED delta, per car per seed:")
for c in cars:
    row = []
    for s in seeds:
        b = B[s].get(c, {'max': 0})
        r = R[s].get(c, {'max': 0})
        row.append("%+6.1f" % (r['max'] - b['max']))
    print("  %-14s %s" % (c, " ".join(row)))
