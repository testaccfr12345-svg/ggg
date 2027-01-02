import sys
from PIL import Image, ImageDraw
def sheet(items, out, cols=3, W=480, H=270):
    rows = (len(items) + cols - 1) // cols
    s = Image.new('RGB', (W * cols, H * rows))
    for k, (path, label) in enumerate(items):
        im = Image.open(path).convert('RGB').resize((W, H))
        d = ImageDraw.Draw(im)
        for i in range(1, 10):
            d.line([(i * W // 10, 0), (i * W // 10, H)], fill=(120, 120, 120))
            d.line([(0, i * H // 10), (W, i * H // 10)], fill=(120, 120, 120))
        d.rectangle([0, 0, 90, 14], fill=(0, 0, 0))
        d.text((3, 2), label, fill=(255, 255, 0))
        s.paste(im, ((k % cols) * W, (k // cols) * H))
    s.save(out)
