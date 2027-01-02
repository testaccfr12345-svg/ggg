# all surfaces of this set. Colours are sRGB 0..255, photos are Poly Haven (CC0)
from mk import *
# --- metal
surf('steel', col=(118, 122, 124), rough=.36, photo='blue_metal_plate', pmix=.35, psat=0, tile=3, hd=.004, wear=.25, wearcol=(158, 160, 160), scr=.3, grime=.6, drip=.1, rust=.08)
surf('machined', col=(128, 130, 128), rough=.30, photo='blue_metal_plate', pmix=.3, psat=0, tile=2.4, hd=.002, chrome=.25, scr=.5, scrcol=(168, 168, 164), grime=.8, grimecol=(38, 32, 24), drip=0, rust=.12)
surf('nickel', col=(156, 153, 144), rough=.20, chrome=.62, grime=.7, grimecol=(40, 34, 26), drip=0, wear=.3, wearcol=(150, 128, 88), scr=.3, scrcol=(190, 188, 180), fine=.0006, big=.06)
surf('chrome', col=(168, 172, 174), rough=.16, chrome=.7, grime=.5, drip=0, scr=.2, scrcol=(200, 202, 204), fine=.0004, big=.05)
surf('brass', col=(150, 116, 58), rough=.30, chrome=.42, grime=.85, grimecol=(38, 30, 16), drip=0, wear=.5, wearcol=(196, 162, 92), scr=.35, scrcol=(196, 164, 100), fine=.0008)
surf('iron', col=(44, 45, 46), rough=.50, photo='rusty_metal_04', pmix=.25, psat=0, tile=3, hd=.006, wear=.5, wearcol=(92, 90, 86), rust=.24, grime=.6, drip=.2, foot=.4)
surf('hole', col=(9, 9, 10), rough=.9, grime=0, drip=0, ao=0, round=0, tone=0)
surf('black', col=(24, 24, 26), rough=.46, grime=.4, drip=.05, wear=.25, wearcol=(66, 66, 66), dust=.25, big=.1)
surf('rubber', col=(26, 26, 27), rough=.75, grime=.4, drip=0, dust=.5, foot=.25)
