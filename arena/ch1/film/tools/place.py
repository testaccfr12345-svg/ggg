#!/usr/bin/env python3
"""place.py [OUT.rbxl] : the place for film tests: the real game started in Map_M1, plus simple stand-ins for people who are not built yet."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.abspath(HERE + '/../../tools'))
import build, core
OUT = str(core.SCRATCH / 'film_work/film.rbxl')
def make(out=OUT, map_='Map_M1', quiet=False):
    old = build.manifest
    build.manifest = lambda: old() + [build.Step('../film/dev/standins.lua -')]
    try: return build.build(out, only=map_, quiet=quiet)
    finally: build.manifest = old
if __name__ == '__main__': make(*(sys.argv[1:] or [OUT]))
