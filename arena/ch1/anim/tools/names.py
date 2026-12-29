"""which names of poses, acts, things, gaits, moods do missions, scenes and servers use that PeopleLife does not know"""
import collections, glob, os, re, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/")
life = open(R + "shared/PeopleLife.lua").read()
poses = set(re.findall(r'\npose\("(\w+)"', life)) | {n + s for n in ("pistol", "rifle", "shotgun", "uzi") for s in ("_low", "_aim")}
acts = set(re.findall(r'\n\s*(?:act|held|glance)\("(\w+)"', life)) | set(re.findall(r'\n\s*A\.(\w+)\s*=', life))
for m in re.finditer(r'for (?:other), \w+ in pairs\(\{([^}]*)\}\)', life): acts |= set(re.findall(r'(\w+)\s*=', m[1]))
THINGS = set(re.findall(r'(\w+) = \{ arm = ', life))
use = {k: collections.defaultdict(set) for k in ("pose", "act", "hold", "gait", "mood")}
for f in glob.glob(R + "missions/*.lua") + glob.glob(R + "server/*.lua") + glob.glob(R + "shared/*.lua") + glob.glob(R + "client/*.lua"):
    n = f.split("/")[-1]
    if n.startswith(("PeopleLife", "PeopleClips", "PeopleAnim", "Fight", "Soldier", "Gun", "Knife")) or n.endswith("_Words.lua"): continue
    s = open(f, errors="ignore").read()
    for k in use:
        for m in re.finditer(r'\b%s\s*=\s*"([\w ]+)"' % k, s): use[k][m[1]].add(n)
        for m in re.finditer(r'"%s"\s*,\s*"[\w.]+"\s*,\s*"([\w ]+)"' % k, s): use[k][m[1]].add(n)
        for m in re.finditer(r'\["%s"\]\s*=\s*"([\w ]+)"' % k, s): use[k][m[1]].add(n)
        for m in re.finditer(r'SetAttribute\("%s",\s*"([\w ]+)"' % k.capitalize(), s): use[k][m[1]].add(n)
known = {"pose": poses, "act": acts | poses, "hold": THINGS | {"none"}, "gait": {"calm", "tired", "fast", "wounded_free", "sneaking", "run", "run_scared"}, "mood": {"calm", "tired", "afraid", "angry", "cold", "sad"}}
for k in use:
    bad = {n: sorted(v) for n, v in use[k].items() if n not in known[k]}
    print(k, len(use[k]), "used; not known:", bad)
if len(sys.argv) > 1:
    for k in use:
        if k != "mood": print(k, "; ".join("%s (%s)" % (n, ",".join(x.replace(".lua", "") for x in sorted(v))) for n, v in sorted(use[k].items())))
