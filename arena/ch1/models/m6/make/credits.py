"""writes ../../CREDITS_m6.md"""
import re, glob, os, paths
H = paths.HERE0; T = {os.path.basename(f): open(f).read() for f in glob.glob(H + '/*.py') if os.path.basename(f) not in ('get.py', 'credits.py')}
import get; used = {}
L = {}; exec(open(paths.HERE + '/surfs.py').read().replace('from kit import surf', "def surf(name, like=None, **k): L[name] = {**(L.get(like, {}) if like else {}), **k}; return name"), {'L': L})
for f, t in T.items():
    for i in get.TEX: re.search("'%s'" % i, t) and used.setdefault(i, set()).add(f)
    for m in set(re.findall(r"'([a-z_0-9]+)'", t)): L.get(m, {}).get('photo') and used.setdefault(L[m]['photo'], set()).add(f)
o = ['# Sources of the set "m6" (the mansion)', '', 'All CC0 1.0 (public domain, no credit needed): https://polyhaven.com/license and https://docs.ambientcg.com/license/', 'Everything else is made for this game by the scripts in `m6/make/` (shapes, leaves, needles, wall dirt, cards, dials, screens). Prices, bar codes and shop names are invented. Writing on the cards: fonts Kalam, Patrick Hand, Special Elite (open licences OFL 1.1 / Apache 2.0, only as drawn pictures).', '', '| source | kind | link | licence | used in |', '|---|---|---|---|---|']
o += [f"| {i} | surface | https://polyhaven.com/a/{i} | CC0 1.0 | {', '.join(sorted(f))} |" for i, f in sorted(used.items())] + ['| Rust006 | surface | https://ambientcg.com/view?id=Rust006 | CC0 1.0 | rust on all iron |', '| ingwe_beach_sunny | photo (HDRI, cut out) | https://polyhaven.com/a/ingwe_beach_sunny | CC0 1.0 | things.py: the store picture in the frames |']
open(paths.OUT + '/../CREDITS_m6.md', 'w').write('\n'.join(o) + '\n'); print(len(o) - 7, 'sources')
