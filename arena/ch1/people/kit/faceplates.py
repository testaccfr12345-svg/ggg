"""faceplates.py: python people/kit/faceplates.py  -> people/FacePlates.fbx + FacePlates.json
Shared by everybody: the round R6 head as our own mesh ("Head") and the ten thin plates that lie over its front."""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
try:
    import bpy  # noqa
except ImportError:
    V = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
    sys.exit(subprocess.call([V, os.path.abspath(__file__)]))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import blend
import face

out = os.path.dirname(HERE)
blend.start()
objs = {n: (o, dict(i, block=None)) for n, (o, i) in blend.face_plates().items()}
objs["Head"] = blend.head_mesh("Head")
blend.export(os.path.join(out, "FacePlates.fbx"), objs)
plates = {n: {k: v for k, v in i.items() if k != "block"} for n, (o, i) in objs.items()}
json.dump(dict(fbx="FacePlates.fbx", about="all places in head space; a cell of the sheet is 512 x 204", eyes=face.EYES, mouths=face.MOUTHS, plates=plates), open(os.path.join(out, "FacePlates.json"), "w"), indent=1)
print({n: (i["triangles"], i["size"], i["offset"]) for n, i in plates.items()})
