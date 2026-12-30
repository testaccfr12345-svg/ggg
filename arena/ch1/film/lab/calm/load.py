"""load.py: reads what take.lua said (log.txt of the run) -> D[shot][who] = (first picture, array n x 6 x (x y z rx ry rz)), cam, hat. 60 pictures a second."""
import re, base64, collections, numpy as np
def load(path):
    buf = collections.OrderedDict()
    for l in open(path, errors='replace'):
        m = re.search(r'BAKE\s+(\S+)\s+(\S+)\s+(\S+)\s+(\d+)\s+(\S+)\s+END', l)
        if m: buf.setdefault(m.group(1, 2, 3, 4), []).append(m.group(5))
    D = collections.OrderedDict()
    for (shot, who, kind, w), parts in buf.items():
        a = np.frombuffer(base64.b64decode(''.join(parts)), np.float32).astype(float).reshape(-1, int(w)); d = D.setdefault(shot, {})
        if who == 'cam': d['cam'] = a
        else: f = int(re.search(r'-?\d+', kind).group()); d[who] = (f, a.reshape(len(a), -1, 6))
    return D
