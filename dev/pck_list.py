import sys, os
sys.path.insert(0, 'tools')
from make_patch import read_pck

e = read_pck('build/patch/overdrive-patch-2ff97f4.pck')
stex = [x for x in e if x[0].endswith('.stex')]
imp = [x for x in e if x[0].endswith('.import')]
print('files:', len(e),
      '| stex:', len(stex), sum(x[1] for x in stex), 'bytes',
      '| import:', len(imp), sum(x[1] for x in imp), 'bytes')
if stex:
    print('sample:', stex[0][0], stex[0][1])
print('pck bytes:', os.path.getsize('build/patch/overdrive-patch-2ff97f4.pck'))
