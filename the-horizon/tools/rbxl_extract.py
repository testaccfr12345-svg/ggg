import sys, struct
sys.path.insert(0, '.')
import rbxl
ic, pr, pa, z = rbxl.load('/home/user/roblox-test/base/Base.rbxl')
def path(r):
    out = []
    while r is not None and r != -1:
        out.append(pr.get(r, {}).get('Name', ic.get(r, '?'))); r = pa.get(r)
    return '/'.join(reversed(out))
want = sys.argv[1:]
import os
os.makedirs('src', exist_ok=True)
for r, c in ic.items():
    if c in ('Script', 'LocalScript', 'ModuleScript'):
        p = path(r)
        if any(w in p for w in want):
            fn = 'src/' + p.replace('/', '__') + '.lua'
            open(fn, 'w').write(pr.get(r, {}).get('Source', ''))
            print(c, p, r, len(pr.get(r, {}).get('Source', '')))
