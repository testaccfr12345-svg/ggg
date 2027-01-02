#!/usr/bin/env python3
"""Fetches the free pictures (Poly Haven, CC0) and lettering (Google Fonts, OFL) of this set into the work folder: python3 sources.py"""
import json, os, sys, urllib.request
import kit_paths
sys.path.insert(0, kit_paths.MONEY); os.environ['HIT_WORK_MONEY'] = kit_paths.WORK
import sources as S
TEX = 'concrete_wall_006 wood_table_worn wood_cabinet_worn_long brown_planks_05 rough_linen green_metal_rust blue_metal_plate rusty_metal_04 worn_plaster_wall rough_plaster_broken brick_wall_001 brown_leather'.split()
FONTS = {'AbrilFatface': 'abrilfatface/AbrilFatface-Regular.ttf', 'Kalam': 'kalam/Kalam-Regular.ttf', 'KalamB': 'kalam/Kalam-Bold.ttf', 'PermanentMarker': 'permanentmarker/PermanentMarker-Regular.ttf', 'Reenie': 'reeniebeanie/ReenieBeanie.ttf', 'Oldstandard': 'oldstandardtt/OldStandardTT-Bold.ttf', 'Oswald': 'oswald/Oswald%5Bwght%5D.ttf'}
if __name__ == '__main__':
    for n in TEX:
        try: S.texture(n); print('ok', n, flush=True)
        except Exception as e: print('no', n, e)
    for n, p in FONTS.items():
        for lic in ('ofl', 'apache'):
            try: S.save(f'https://raw.githubusercontent.com/google/fonts/main/{lic}/{p}', f'{S.WORK}/fonts/{n}.ttf'); print('ok', n, lic); break
            except Exception as e: err = e
        else: print('no', n, err)
