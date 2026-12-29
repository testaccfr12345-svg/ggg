# runs one family: python -I <family>.py shape | bake | paint | write | all      (shape, bake and write need Blender, paint does not)
import sys, time


def run(shape, bake, paint, write):
    m = sys.argv[1:] or ['all']; t = time.time()
    if 'all' in m: m = ['shape', 'bake', 'paint', 'write']
    for k, f in (('shape', shape), ('bake', bake), ('paint', paint), ('write', write)):
        if k in m: f(); print(f'-- {k} {time.time() - t:.1f} s', flush=True); t = time.time()
