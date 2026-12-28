"""the set m6 borrows the tools of the set house (kit, parts, look, tiles ...): only the folders are other ones"""
import os, sys
HERE0 = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.dirname(HERE0); HERE = os.path.join(OUT, '../house/make'); TEX = OUT + '/tex'
WORK = os.environ.get('M6_WORK') or '/tmp/claude-0/s/397983799441/scratchpad/runs/m6models'
if not os.path.isdir(os.path.dirname(WORK)): WORK = '/tmp/m6_work'
SRC = WORK + '/src'
for d in (TEX, SRC, WORK + '/cache'): os.makedirs(d, exist_ok=True)
sys.dont_write_bytecode = True
if HERE not in sys.path: sys.path.append(HERE)
