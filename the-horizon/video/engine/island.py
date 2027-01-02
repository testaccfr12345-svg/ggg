import sys, re, json
sys.path.insert(0, '/home/user/ggg/the-horizon/video/engine')
from trim import *

def floats(v):
    u = np.asarray(v, '<f4').view(np.uint32); u = ((u << 1) | (u >> 31)) & 0xffffffff
    return np.stack([u >> 24, (u >> 16) & 255, (u >> 8) & 255, u & 255]).astype(np.uint8).tobytes()

def main(src, live, out, pad=(7990, 6, 3926), ox=(7150, 8340), oz=(3050, 4150), gx=(6400, 9600), gz=(2500, 5600)):
    P = Place(src); K, N = P.klass, P.name; drop = set()
    def kill(r): drop.update(P.sub(r))
    top = {K[r]: r for r in P.kids[-1]}
    for r in P.kids[top['ServerStorage']]:
        if N[r].startswith('_') or N[r] in ('Tool3PStudio', 'MapGen', 'Eclipse Animator Saves'): kill(r)
    part = {'Part', 'MeshPart', 'WedgePart', 'CornerWedgePart', 'TrussPart', 'UnionOperation', 'SpawnLocation'}
    ws = top['Workspace']; sys.setrecursionlimit(100000)
    def inside(r): x, _, z = P.pos[r]; return ox[0] < x < ox[1] and oz[0] < z < oz[1]
    def walk(r):
        i = o = 0
        if K[r] == 'SpawnLocation' and P.parent[r] == ws: return 1, 0
        if K[r] in part: i, o = (1, 0) if inside(r) else (0, 1)
        for c in P.kids[r]:
            a, b = walk(c); i += a; o += b
        if o and not i and K[r] != 'Terrain' and r != ws and P.parent[r] != ws: kill(r)
        elif o and not i and K[r] in part: kill(r)
        return i, o
    print('workspace parts kept, dropped', walk(ws))
    g, n = cut_ground(live + '/chunks.idx', live + '/smooth.bin', *gx, *gz); print('ground chunks', n, len(g))
    def edit(c, p, t, ids, b, q):
        if c == 'Terrain' and p == 'SmoothGrid': return struct.pack('<I', len(g)) + g
        if c == 'SpawnLocation' and p == 'CFrame':
            n = int(sum(1 for r in ids if int(r) not in drop)); return b'\x02' * n + floats([pad[0] + 10 * k for k in range(n)]) + floats([pad[1]] * n) + floats([pad[2]] * n)
        if c == 'Terrain' and p == 'PhysicsGrid': return struct.pack('<I', 0)
    print('objects', P.write(out, drop, edit), 'of', len(K)); return P, drop

if __name__ == '__main__': main(*sys.argv[1:4])
