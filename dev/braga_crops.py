from PIL import Image
im = Image.open('/downloads/v_braga4.png').convert('RGB')
W, H = im.size
k = W / 1429.0
def crop(name, box, scale=2):
    b = tuple(int(v * k) for v in box)
    c = im.crop(b)
    c = c.resize((c.size[0] * scale, c.size[1] * scale), Image.NEAREST)
    c.save('/downloads/crop_%s.png' % name)
    print(name, b, '->', c.size)

crop('minimap', (1140, 10, 1429, 200), 3)
crop('trees', (900, 180, 1180, 420), 2)
# line brightness check on this circuit too
def stats(name, box):
    b = tuple(int(v * k) for v in box)
    px = list(im.crop(b).getdata()); n = len(px)
    lum = [(p[0]*0.299 + p[1]*0.587 + p[2]*0.114) for p in px]
    print('%-14s mean=%5.1f max=%5.1f clipped=%4.1f%%' % (name, sum(lum)/n, max(lum), 100.0*sum(1 for l in lum if l >= 250)/n))
stats('braga line L', (100, 690, 190, 800))
stats('braga tarmac', (600, 700, 900, 800))
