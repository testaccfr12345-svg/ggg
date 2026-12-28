"""light.py: the final cut of the intro film LIGHT (125.35 s, 29 shots). film2.py = first staging, film_v2.py = the new times, here = every shot that was staged again, the words, faces and sounds.
python3 light.py sheet OUT.png S03@4.2 ...   pictures        | video OUT.mp4 T0 T1 fps   moving
python3 light.py write                       the tables of the game (src/shared)  | check   jumps, necks, twisted chests, arms in front of faces"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import film2 as F
import film_v2 as B
from film_v2 import *
import film_v2
SH = dict(F.SH); CAM = F.CAM; START = F.START
yawof = lambda M: np.degrees(np.arctan2(-M[0, 2], -M[2, 2]))
wrap = lambda a: (a + 180) % 360 - 180
def straight(r, lim=4):
    """chest and legs look the same way (his rule): each boot stays where it is, the leg turns about its own length after the chest"""
    a = yawof(r['torso']); m = np.mean([wrap(yawof(r[q]) - a) for q in ('rl', 'll')]); d = np.clip(m, -lim, lim) - m
    if abs(d) < .05: return r
    for q in ('rl', 'll'): r[q] = r[q].copy(); r[q][:3, :3] = r[q][:3, :3] @ rot(0, d, 0)
    return r
_draw = F.draw
def draw(g, r, who, *a, **k): return F.draw(g, straight(r), who, *a, **k)

# ------------------------------------------------------------------ the shots that were staged again
def put(n, keys=None, hand=None, len_=None):
    d, K, h = CAM[n]; CAM[n] = (len_ or d, keys or K, h if hand is None else hand)
def shot_new(n):
    def d(f): SH[n] = f; F.SH[n] = f; return f
    return d
for n in list(SH): # all others: only the legs are put straight
    pass
F.draw_plain = F.draw
def _all(g, r, who, *a, **k): return F.draw_plain(g, straight(r), who, *a, **k)
F.draw = _all
