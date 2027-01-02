"""where things are. HOUSE_WORK = folder for downloads and half finished things (not in git)"""
import os, glob
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.dirname(HERE)            # arena/ch1/models/house
TEX = OUT + '/tex'
WORK = os.environ.get('HOUSE_WORK') or next(iter(glob.glob('/tmp/claude-0/s/*/scratchpad/work_models/house')), '/tmp/house_work')
SRC = WORK + '/src'
for d in (TEX, SRC, WORK + '/cache'): os.makedirs(d, exist_ok=True)
