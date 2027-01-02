"""pack3.py: tracks of six blocks -> CutData3.lua, the same form as CutData (CutCore.actors reads it)"""
import base64, os, subprocess, sys
import numpy as np
def rotvec(R):
    from mathutils import Matrix
    q = Matrix(R.tolist()).to_quaternion(); a = q.angle; v = np.array(q.axis) * a
    if a > np.pi: v = np.array(q.axis) * (a - 2 * np.pi)
    return v
def write(tracks, path):
    data, rows = b"", []
    for (shot, who), F in tracks.items():
        X = np.array([[np.concatenate([m[:3, 3] * 256, rotvec(m[:3, :3]) * 32767 / np.pi]) for m in f] for f in F]); n = len(F); I = np.round(X).astype(np.int64).reshape(n, 36); assert abs(I).max() < 32768, (shot, who); d = np.diff(np.concatenate([np.zeros((1, 36), np.int64), I]), axis=0).T; rows.append((shot, who, 0, n, len(data))); data += ((d + 32768) % 65536 - 32768).astype("<i2").tobytes()
    try: import zstandard
    except ImportError: z = subprocess.run(["python3", "-c", "import sys,zstandard;sys.stdout.buffer.write(zstandard.ZstdCompressor(level=19).compress(sys.stdin.buffer.read()))"], input=data, stdout=subprocess.PIPE, check=True).stdout
    else: z = zstandard.ZstdCompressor(level=19).compress(data)
    s = base64.b64encode(z).decode(); t = "\n".join('\t\t{ "%s", "%s", %d, %d, %d },' % r for r in rows)
    open(path, "w").write(f'-- THE HIT: the black car of the opening film and Vargo who gets out of it (ReplicatedStorage.CutData3), made in Blender by film/lab/car.py. Do not type in here\n-- the same form as CutData. A car = body, rear door toward the shop, wheels FL FR RL RR\nreturn {{\n\tsize = {len(data)},\n\ttracks = {{\n{t}\n\t}},\n\tdata = "{s}",\n}}\n'); print(os.path.basename(path), len(data), "->", len(s))
