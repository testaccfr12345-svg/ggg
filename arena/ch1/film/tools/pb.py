#!/usr/bin/env python3
"""pb.py OUT.jpg GUN1@1.2 TAKE1@2 ...: pictures of the opening by shot and second (preview.py stills wants film seconds). pb.py list: the timetable"""
import re, subprocess, sys
from pathlib import Path
C = Path(__file__).resolve().parents[2]; s = (C / 'src/shared/Payback.lua').read_text(); T = 0; at = {}
for m in re.finditer(r'\{ id = "(\w+)", place = "\w+", len = ([\d.]+)(.*?)(?=\n\t\{ id = |\n\}\n)', s, re.S):
    at[m[1]] = T; T += float(m[2]); d = re.search(r'dark = \{ ([\d.]+), ([\d.]+)', m[3]); T += float(d[2]) if d else 0
if sys.argv[1] == 'list':
    for k, v in at.items(): print(f'{k:6} {v:.2f}')
    print('end', round(T, 2)); sys.exit()
a = [x for x in sys.argv[2:] if '@' in x]; rest = [x for x in sys.argv[2:] if '@' not in x]
sec = ['%.3f' % (at[x.split('@')[0]] + float(x.split('@')[1])) for x in a]
sys.exit(subprocess.call([sys.executable, str(C / 'film/tools/preview.py'), 'stills', sys.argv[1], *sec, *rest]))
