#!/usr/bin/env python3
"""writes ../../CREDITS_house.md (beside the folders of all sets): every free source that is really used by the files of this folder, with link and licence"""
import re, glob, os, json
H = os.path.dirname(os.path.abspath(__file__)); T = {os.path.basename(f): open(f).read() for f in glob.glob(H + '/*.py') if os.path.basename(f) not in ('fetch.py', 'credits.py')}; import fetch
used = lambda i: sorted({f for f, t in T.items() if re.search(r"['\"/]%s['\":/]" % re.escape(i), t)})
rows = [(i, 'surface', f'https://polyhaven.com/a/{i}', used(i)) for i in fetch.PH_TEX] + [(i, 'model', f'https://polyhaven.com/a/{i}', used(i)) for i in fetch.PH_MODEL] + [(i, 'surface', f'https://ambientcg.com/view?id={i}', used('acg_' + i)) for i in fetch.ACG]
rows = [r for r in rows if r[3]]
m = json.load(open(H + '/../models.json')); o = ['# Sources of the set "house"', '', 'All sources below are CC0 1.0 (public domain, no credit needed): https://polyhaven.com/license and https://docs.ambientcg.com/license/', 'Everything that is not in the list was made for this game: all shapes in Blender by the scripts in `make/`, landscapes, rugs, cow hide, wall tiles, wallpaper and leaves drawn by `make/painter.py`, `make/tiles.py`, `make/plants.py`.', 'Writing and brand marks on the finished models were painted out. No text can be read on any piece.', '', '| source | kind | link | licence | used in |', '|---|---|---|---|---|'] + [f"| {i} | {k} | {u} | CC0 1.0 | {', '.join(f)} |" for i, k, u, f in sorted(rows, key=lambda r: (r[1], r[0].lower()))]
open(H + '/../../CREDITS_house.md', 'w').write('\n'.join(o) + '\n'); print(len(rows), 'sources,', len(m['models']), 'models')
