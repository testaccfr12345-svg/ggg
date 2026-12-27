from layout import *
import json
f=lambda L:'['+','.join('('+','.join('%.4f'%v for v in p)+')' for p in L)+']'
o=[]
for i,k in enumerate(rocks):
    c=''.join(' | bisect(normal=(%.3f,%.3f,%.3f), offset=%.3f)'%p for p in k['pl'])
    o.append('rock%d = icosphere(1,3)%s | scale(%.3f,%.3f,%.3f) | remesh(0.016) | deform("noise", amount=0.02, scale=9, octaves=4, seed=%d) | rot(%.1f,%.1f,0) | rot(0,0,%.1f) | move(%.3f,%.3f,%.3f) | mat("rock")'%(i,c,*[v*1.3 for v in k['s']],i,k['roll'],k['pitch'],k['yaw'],*k['p']))
for i,k in enumerate(sticks):
    o.append('stick%d = extrude2d(%s, %.3f, %.3f, plane="xz") | rot(0,0,%.1f) | rot(0,%.1f,0) | rot(0,0,%.1f) | move(%.3f,%.3f,%.3f) | flat() | mat("stick%d")'%(i,f(k['poly']),-k['t']/2,k['t']/2,k['roll'],k['ti'],k['az'],*k['a'],i))
open('camp.sculta','w').write('\n'.join(o));json.dump([dict(a=k['a'],ti=k['ti'],az=k['az'],roll=k['roll']) for k in sticks],open('sticks.json','w'))
