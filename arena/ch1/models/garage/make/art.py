#!/usr/bin/env python3
"""labels for the things of the garage -> work folder art/*.png (python3 art.py)"""
import os, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
W = Path(os.environ.get('HIT_WORK_M4', '/tmp/claude-0/s/397983799441/scratchpad/work_models/garage')) / 'art'; F = str(Path(__file__).resolve().parents[4] / 'ui/mockups/Oswald.ttf'); H = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
def f(n, hand=False):
    q = ImageFont.truetype(H if hand else F, n)
    if not hand:
        try: q.set_variation_by_axes([700])
        except Exception: pass
    return q
def pic(name, w, h, lines, bg=None, fg=(20, 20, 20), frame=0, hand=False, turn=0):
    im = Image.new('RGBA', (w, h), (*(bg or fg), 255 if bg else 0)); d = ImageDraw.Draw(im)
    if frame: d.rectangle((frame, frame, w - frame, h - frame), outline=fg, width=max(3, frame // 3))
    for t, y, s in lines: b = d.textbbox((0, 0), t, font=f(s, hand)); d.text((w / 2 - (b[0] + b[2]) / 2, y - (b[1] + b[3]) / 2), t, font=f(s, hand), fill=(*fg, 255))
    (im.rotate(turn, Image.BICUBIC) if turn else im).save(W / f'{name}.png')
pic('sand', 512, 200, [('SAND', 100, 170)], fg=(222, 216, 200)); pic('fire', 512, 128, [('FOR FIRE ONLY', 64, 82)], fg=(222, 216, 200))
pic('left', 512, 256, [('LEFT IN CARS', 84, 92), ('ask at the booth', 190, 52)], (214, 208, 188), (32, 44, 40), 12)
pic('order', 320, 400, [('OUT OF', 96, 88), ('ORDER', 196, 96), ('pay the man', 320, 46)], (226, 222, 206), (150, 38, 30))
pic('pay', 512, 128, [('PAY HERE', 64, 96)], (38, 78, 72), (226, 222, 204)); pic('lift', 512, 300, [('DO NOT', 80, 110), ('STAND UNDER', 200, 96)], (196, 160, 60), (24, 24, 24), 12)
pic('battery', 256, 128, [('12 V', 64, 88)], (200, 196, 180), (30, 34, 40)); pic('eleven', 256, 256, [('11', 128, 190)], fg=(222, 216, 200)); pic('kg', 512, 128, [('2 PERSONS  -  1200 KG', 64, 54)], (190, 188, 176), (28, 30, 32), 8)
im = Image.new('RGBA', (512, 128), (30, 30, 31, 255)); d = ImageDraw.Draw(im); [d.polygon([(x, 128), (x + 64, 128), (x + 192, 0), (x + 128, 0)], fill=(200, 164, 56, 255)) for x in range(-192, 512, 128)]; im.save(W / 'haz.png')
im = Image.new('RGBA', (128, 128), (226, 224, 214, 255)); d = ImageDraw.Draw(im); d.arc((14, 24, 114, 124), 200, 340, fill=(30, 30, 30), width=6); d.line((64, 78, 92, 46), fill=(170, 40, 30), width=6); im.save(W / 'gauge.png')
