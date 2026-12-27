import sys, re, json, collections
sys.path.insert(0, '/home/user/ggg/the-horizon/video/engine')
from trim import *
def ids(path):
    P = Place(path); R = collections.defaultdict(set)
    for nm, b in P.ch:
        if nm != b'PROP': continue
        cid = struct.unpack_from('<i', b, 0)[0]; l = u32(b, 4); p = b[8:8 + l].decode()
        if p in ('SmoothGrid', 'PhysicsGrid'): continue
        k = 'Source' if p == 'Source' else P.cls[cid][0] + '.' + p
        for m in re.findall(rb'(?:rbxassetid://|asset/\?id=)(\d{5,})', b): R[k].add(int(m))
        if p == 'Source':
            for m in re.findall(rb'(?<![\d.])(\d{9,15})(?![\d.])', b): R['SourceNum'].add(int(m))
    return P, R
if __name__ == '__main__':
    P, R = ids(sys.argv[1]); al = set()
    for k, v in sorted(R.items(), key=lambda a: -len(a[1])): print(k, len(v), end=' | '); al |= v
    print('\nall', len(al)); json.dump({k: sorted(v) for k, v in R.items()}, open(sys.argv[2], 'w'))
