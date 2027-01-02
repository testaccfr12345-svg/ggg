# do pieces of a picture lie on each other? ./run.sh overlap.py Set ..   (share of used picture points that belong to two faces of different islands)
from kit import *
for s in sys.argv[1:]:
    reset(); bpy.ops.wm.open_mainfile(filepath=f'{BL}/{s}.blend'); N = 1024; own = np.full((N, N), -1, np.int32); bad = {}; used = 0; fid = 0; nm = []
    from bpy_extras.mesh_utils import mesh_linked_uv_islands
    for o in [bpy.data.objects[n] for n in bpy.context.scene['names'].split(',')]:
        me = o.data; u = me.uv_layers[0].data
        for isl in mesh_linked_uv_islands(me):
            nm.append(o.name); me.calc_loop_triangles(); S = set(isl); mask = np.zeros((N, N), bool)
            for t in (t for t in me.loop_triangles if t.polygon_index in S) if len(isl) < 0 else ():
                pass
            for i in isl:
                L = [u[l].uv for l in me.polygons[i].loop_indices]
                for k in range(1, len(L) - 1):
                    a, b, c = [np.array(q) * N for q in (L[0], L[k], L[k + 1])]; x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int); x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int); x0, y0 = max(x0, 0), max(y0, 0); X, Y = np.meshgrid(np.arange(x0, min(x1, N)) + .5, np.arange(y0, min(y1, N)) + .5)
                    if X.size == 0: continue
                    d = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
                    if abs(d) < 1e-9: continue
                    w1 = ((X - a[0]) * (c[1] - a[1]) - (Y - a[1]) * (c[0] - a[0])) / d; w2 = ((b[0] - a[0]) * (Y - a[1]) - (b[1] - a[1]) * (X - a[0])) / d; mask[y0:min(y1, N), x0:min(x1, N)] |= (w1 > .02) & (w2 > .02) & (w1 + w2 < .98)
            hit = mask & (own >= 0)
            if hit.any():
                k = (nm[own[hit][0]], o.name); bad[k] = bad.get(k, 0) + int(hit.sum())
            own[mask] = fid; used += int(mask.sum()); fid += 1
    print(s, 'islands', fid, 'used', used, 'doubled', sum(bad.values()), dict(sorted(bad.items(), key=lambda q: -q[1])[:5]), flush=True)
