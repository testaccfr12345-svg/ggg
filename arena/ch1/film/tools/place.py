#!/usr/bin/env python3
"""place.py [OUT.rbxl] : the place for film tests: the real game started right in a map, plus simple stand-ins for people who are not built yet.
make(map_, sets): sets = False leaves the sets of the intro film out, scenes of other parts do not need them"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.abspath(HERE + '/../../tools'))
import build, core
OUT = str(core.SCRATCH / 'film_work/film.rbxl')
def step_of(map_):
    """the name --map wants: one step of the manifest may make two maps"""
    return next((s.flags['map'] for s in build.manifest() if 'map' in s.flags and any(m.endswith('.' + map_) for m in s.makes)), map_)
def make(out=None, map_='Map_M1', quiet=False, sets=True):
    only = step_of(map_); out = out or str(core.SCRATCH / f"film_work/{map_}{'' if sets else '_plain'}.rbxl"); old = build.manifest
    build.manifest = lambda: [s for s in old() if sets or 'film' not in s.name] + [build.Step('../film/dev/standins.lua -')]
    try: build.build(out, dev='Lab' in map_, only=only, quiet=quiet)
    finally: build.manifest = old
    return out
if __name__ == '__main__': print(make(*(sys.argv[1:] or [OUT])))
