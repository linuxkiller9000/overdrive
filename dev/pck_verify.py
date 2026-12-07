import struct, hashlib, os

PCK = 'build/patch/overdrive-patch-2ff97f4.pck'
d = open(PCK, 'rb').read()

magic, version = struct.unpack('<II', d[:8])
off = 8 + 12 + 64
if version >= 2:
    file_base = struct.unpack('<I', d[off:off + 4])[0]
    off = file_base
cnt = struct.unpack('<I', d[off:off + 4])[0]
off += 4
entries = []
for _ in range(cnt):
    plen = struct.unpack('<I', d[off:off + 4])[0]
    off += 4
    name = d[off:off + plen].rstrip(b'\x00').decode()
    off += plen
    o, s = struct.unpack('<QQ', d[off:off + 16])
    off += 16 + 16
    entries.append((name, o, s))

same = diff = missing = 0
for name, o, s in entries:
    if not name.endswith('.stex'):
        continue
    rel = name.replace('res://', '')
    if not os.path.exists(rel):
        missing += 1
        print('missing on disk:', rel)
        continue
    a = hashlib.sha256(d[o:o + s]).hexdigest()
    b = hashlib.sha256(open(rel, 'rb').read()).hexdigest()
    if a == b:
        same += 1
    else:
        diff += 1
        print('DIFFERENT:', rel)
print('stex in pak: identical to disk =', same, '| different =', diff, '| missing =', missing)
