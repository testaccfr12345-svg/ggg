"""puts the flat picture of the chat onto the glass of the phone in his hand"""
import os
import numpy as np
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__)) + "/"
im = Image.open(D + "a/chat_flat.png").convert("RGBA"); w, h = im.size
quad = [(593, 180), (877, 190), (875, 768), (565, 778)]
src = [(0, 0), (w, 0), (w, h), (0, h)]
A, B = [], []
for (X, Y), (x, y) in zip(quad, src):
    A += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]; B += [x, y]
im.transform((1792, 828), Image.PERSPECTIVE, np.linalg.solve(np.array(A, float), np.array(B, float)), Image.BICUBIC).save(D + "a/phone_chat.png")
