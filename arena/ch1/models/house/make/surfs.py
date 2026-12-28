"""surfaces of the house: colour (0..255), photo grain (CC0, see fetch.py), wear, dirt. tile = studs one photo covers"""
from kit import surf
# --- woods
surf('mesquite', col=(84, 52, 34), photo='dark_wood', tile=5.2, gain=.75, chroma=.45, rough=.46, rgain=.4, bump=.30, vary=.10, wear=.42, wearcol=(150, 108, 72), wearw=.06, wearr=.12, grime=.75, big=.16, speck=.05, dust=.10, ao=.6)
surf('mesquite_in', like='mesquite', col=(46, 30, 21), wear=.12, rough=.62, dust=.25)
surf('mesquite_top', like='mesquite', col=(92, 58, 37), rough=.36, wear=.5, dust=.05, big=.22)
surf('carved', like='mesquite', col=(74, 45, 29), gain=.6, wear=.55, grime=.9)
surf('oldwood', col=(104, 80, 56), photo='rough_wood', turn=True, tile=2.4, gain=.7, chroma=.4, rough=.78, bump=.55, vary=.12, wear=.25, wearcol=(150, 126, 94), grime=.7, big=.18, dust=.2)
surf('oak', col=(142, 104, 66), photo='oak_veneer_01', turn=True, tile=6, gain=.9, chroma=.6, rough=.48, bump=.25, vary=.08, wear=.35, wearcol=(178, 146, 104), grime=.6, big=.12, dust=.1)
surf('walnut', col=(96, 66, 46), photo='walnut_veneer', turn=True, tile=6, gain=1.1, chroma=.6, rough=.42, bump=.22, vary=.08, wear=.35, wearcol=(150, 112, 78), grime=.6, big=.14, dust=.1)
surf('ply', col=(150, 122, 86), photo='plywood', tile=1.7, gain=.9, rough=.68, bump=.2, vary=.06, grime=.6, wear=.2, wearcol=(178, 152, 114))
surf('whitepaint', col=(196, 192, 180), photo='walnut_veneer', turn=True, tile=5, gain=.34, chroma=.1, rgain=.2, rough=.46, bump=.22, wear=.5, wearcol=(116, 88, 62), wearr=.18, grime=.7, grimecol=(70, 60, 46), big=.07, drip=.10, dust=.0, ao=.5)
surf('creampaint', like='whitepaint', col=(178, 166, 138))
surf('greenpaint', like='whitepaint', col=(88, 108, 92), wearcol=(140, 122, 92))
surf('brownpaint', like='whitepaint', col=(98, 66, 46), wearcol=(150, 118, 84), grimecol=(34, 26, 20))
# --- iron and metal
surf('iron', col=(40, 39, 38), photo='rusty_metal_04', tile=5, gain=.25, chroma=.25, rough=.52, rgain=.3, bump=.3, wear=.55, wearcol=(116, 108, 100), wearr=-.12, rust=.18, drip=.2, grime=.5, big=.15, speck=.08)
surf('brass', col=(158, 118, 58), rough=.34, wear=.5, wearcol=(206, 170, 98), wearr=-.1, grime=.95, grimecol=(44, 32, 18), big=.18, speck=.05, bump=.12)
surf('steel', col=(150, 152, 152), rough=.30, wear=.25, wearcol=(190, 192, 190), grime=.8, big=.08, bump=.10)
surf('chrome', col=(172, 176, 178), rough=.16, grime=.7, big=.06, bump=.05, rust=.05)
# --- cloth, leather, paper
surf('saddle', col=(138, 86, 46), photo='fabric_leather_02', tile=1.5, gain=.9, chroma=.5, rough=.44, rgain=.5, bump=.3, wear=.42, wearcol=(176, 124, 78), wearr=.05, grime=.9, grimecol=(38, 24, 14), big=.22, bigs=.9, speck=.05, ao=.6)
surf('saddledark', like='saddle', col=(74, 44, 27), wearcol=(140, 94, 60))
surf('kraft', col=(186, 150, 102), rough=.8, vary=.14, big=.10, grime=.3, bump=.12, ao=.3)
