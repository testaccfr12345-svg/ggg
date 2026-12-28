# opens every finished FBX like a stranger and looks for faults. python qa.py [NAME ..]
#   size and place against models.json, picture points inside 0..1, triangles, sheets seen from one side only, faces nobody can see,
#   plus the project's mesh check (.claude/skills/blender-asset-qa): faces that fight, loose parts, inside out, broken faces
from look import *
REPO = HERE.split('/arena/')[0]; sys.path.insert(0, REPO + '/.claude/skills/blender-asset-qa/scripts')
import qa_check
names = [a for a in sys.argv[1:] if '=' not in a]; D = manifest(); bad = 0
SKIP = {'floating'}     # wall things and lamps hang free, a bundle lies beside another one
for e in D['models']:
    if names and e['name'] not in names: continue
    reset(); out = []
    try: obs = load(e, D)
    except AssertionError as x: print('PLACE', e['name'], x); bad += 1; continue
    except KeyError as x: print('PICTURE', e['name'], x); bad += 1; continue
    for o in obs:
        n = tris(o); h = e['meshes'].get(o.name) or e['meshes'][o.name.split('.')[0]]
        if n != h['triangles']: out.append(f'{o.name}: {n} triangles, list says {h["triangles"]}')
        if h.get('set') and o.data.uv_layers:
            a = np.empty(len(o.data.loops) * 2, np.float32); o.data.uv_layers[0].data.foreach_get('uv', a)
            if a.min() < -.002 or a.max() > 1.002: out.append(f'{o.name}: picture points {a.min():.3f} .. {a.max():.3f}')
        elif h.get('set'): out.append(f'{o.name}: no picture points')
        if max(h['size']) > 20.01: out.append(f'{o.name}: bigger than 20')
    r = qa_check.run(objects=[o.name for o in obs], profile='game', eps=.0015); msgs = [f'E {m}' if isinstance(m, str) else f'E {json.dumps(m)[:260]}' for m in r['errors']] + [f'w {m}' if isinstance(m, str) else f'w {json.dumps(m)[:200]}' for m in r['warnings']]
    msgs = [m for m in msgs if not any(s in m for s in ('non-manifold', 'n-gon', 'ngon', 'material'))]
    q = copies([(o, Matrix.Identity(4)) for o in obs], 'all'); hid = hide_cull(q, e['foot'] > -.01 and 'foot' in e['pivot'], False, 60); share = hid / max(1, len(q.data.polygons) + hid)
    if share > .04: out.append(f'{hid} of {e["triangles"]} triangles can not be seen (all parts shut)')
    print(f"{'--' if out or msgs else 'ok'} {e['name']:18s} {e['triangles']:5d} tris {e['size']}", flush=True); [print('     ', m[:280]) for m in out + msgs]; bad += bool(out)
print('models', len(D['models']), 'with faults of the list', bad)
