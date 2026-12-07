from PIL import Image, ImageFilter

before = Image.open('/downloads/v_jarama7.png').convert('RGB')
after = Image.open('/downloads/v_jarama9.png').convert('RGB')
W, H = before.size
print('sizes', before.size, after.size)
# displayed coords were on a 1429-wide preview; scale to the real 1920
k = W / 1429.0
def sb(b):
    return tuple(int(v * k) for v in b)

boxes = {
    'grass verge': sb((40, 400, 360, 500)),
    'tyre wall': sb((1160, 340, 1420, 460)),
}
def hf(img, box):
    c = img.crop(box).convert('L')
    lap = c.filter(ImageFilter.Kernel((3, 3), [0, -1, 0, -1, 4, -1, 0, -1, 0], scale=1, offset=0))
    px = list(lap.getdata())
    return sum(px) / float(len(px))

for name, box in boxes.items():
    b, a = hf(before, box), hf(after, box)
    print('%-12s box=%s high-freq before=%6.1f after=%6.1f change=%+.0f%%' % (name, box, b, a, (a / max(1e-6, b) - 1.0) * 100.0))

rows = []
for img in (before, after):
    for name, box in boxes.items():
        rows.append(img.crop(box))
w = max(r.size[0] for r in rows)
h = max(r.size[1] for r in rows)
scale = 2
sheet = Image.new('RGB', (w * scale * 2 + 12, h * scale * 2 + 12), (16, 16, 16))
# left column = before, right column = after; top row = verge, bottom row = tyre wall
for i, r in enumerate(rows):
    col = 0 if i < 2 else 1
    row = i % 2
    sheet.paste(r.resize((r.size[0] * scale, r.size[1] * scale), Image.NEAREST),
                (col * (w * scale + 12), row * (h * scale + 12)))
sheet.save('/downloads/mipmap_compare.png')
print('wrote /downloads/mipmap_compare.png', sheet.size, '(left=before, right=after; top=verge, bottom=tyre wall)')
