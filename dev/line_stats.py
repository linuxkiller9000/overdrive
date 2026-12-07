from PIL import Image
im = Image.open('/downloads/v_jarama10.png').convert('RGB')
W, H = im.size
k = W / 1429.0

def stats(name, box):
    b = tuple(int(v * k) for v in box)
    c = im.crop(b)
    px = list(c.getdata())
    n = len(px)
    lum = [(p[0] * 0.299 + p[1] * 0.587 + p[2] * 0.114) for p in px]
    clipped = sum(1 for l in lum if l >= 250)
    print('%-16s mean=%5.1f max=%5.1f clipped(>=250)=%4.1f%%' % (name, sum(lum) / n, max(lum), 100.0 * clipped / n))

# right-hand white edge line, mid frame; tarmac just inside it; grass verge
stats('edge line', (1180, 560, 1215, 700))
stats('tarmac', (700, 700, 1000, 790))
stats('kerb yellow', (455, 430, 640, 455))
stats('grass verge', (100, 450, 350, 520))
