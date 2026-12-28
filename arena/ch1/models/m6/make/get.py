#!/usr/bin/env python3
"""free sources (all CC0) for this set. python3 get.py [name ..]"""
import paths, sys, fetch
TEX = '''dark_wood rough_wood oak_veneer_01 walnut_veneer rusty_metal_04 fabric_leather_02 brown_leather rough_linen plywood granular_concrete scuffed_cement plastered_wall_03 poly_wool_herringbone
plastered_stone_wall worn_plaster_wall pine_bark gravel_floor_02 roof_tiles_14 clay_roof_tiles_02 green_metal_rust'''.split()
if __name__ == '__main__':
    fetch.acg('Rust006'); fetch.acg('Travertine009')
    for i in sys.argv[1:] or TEX:
        print(i, fetch.safe(fetch.tex, i)[1] or 'ok', flush=True)
    import glob, urllib.request; from PIL import Image
    for f in glob.glob(paths.SRC + '/*/*.jpg'): # the painter wants square pictures
        a = Image.open(f); k = min(a.size); a.size[0] != a.size[1] and a.crop((0, 0, k, k)).save(f, quality=95)
    f = paths.SRC + '/ingwe_beach_sunny.jpg'
    if not __import__('os').path.exists(f): open(f, 'wb').write(fetch.get('https://dl.polyhaven.org/file/ph-assets/HDRIs/extra/Tonemapped%20JPG/ingwe_beach_sunny.jpg'))
    # fonts (open licence OFL / Apache, from the engine's own folder): WORK/fonts/{Kalam,PatrickHand,SpecialElite}-Regular.ttf
