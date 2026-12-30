import sys,struct
sys.path.insert(0,'/home/user/ggg/the-horizon/video/engine')
from trim import *
P=Place('/home/user/roblox-test/places/TheHorizonGame.rbxl'); K,N=P.klass,P.name; drop=set()
top={K[r]:r for r in P.kids[-1]}
for r in P.kids[-1]:
    for c in P.kids[r]:
        if K[r]=='ServerStorage' and N[c]=='ZombieSpawn':
            for g in P.kids[c]:
                if N[g]!='Zombies': drop.update(P.sub(g))
            continue
        if K[c] in('Terrain','Camera','StarterPlayerScripts','StarterCharacterScripts'):
            drop.update(x for k in P.kids[c] for x in P.sub(k)); continue
        drop.update(P.sub(c))
Z=[r for r in K if N.get(r)=='Zombies'][0]
for z in P.kids[Z]:
    print(N[z],K[z]); 
    for x in P.sub(z):
        if K[x] in('Script','LocalScript'): drop.update(P.sub(x))
        pass
def edit(c,p,t,ids,b,q):
    if c=='Terrain' and p in('SmoothGrid','PhysicsGrid'): return struct.pack('<I',0)
print(P.write('z.rbxl',drop,edit))
