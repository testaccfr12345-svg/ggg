exec(open('/tmp/claude-0/s/616169558719/scratchpad/thumb/sam/lib.py').read())
o=beast('bear','Idle',.2,(0,0,0),0,{'Jaw_M':(0,0,-66)},scale=1.); me=o.data; b=json.loads(o['bones']); print('Z mats',[m.name for m in me.materials])
im=[n.image for m in me.materials for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]; print('Z',[(i.name,tuple(i.size)) for i in im])
i=im[0]; w,h=i.size; px=np.array(i.pixels[:]).reshape(h,w,4); uv=me.uv_layers.active.data
import colorsys; from collections import defaultdict
E=defaultdict(list); red=set(); hd=o.matrix_world@Vector(b['Head_M']); jw=o.matrix_world@Vector(b['Jaw_M']); print('Z head',[round(x,2) for x in hd],'jaw',[round(x,2) for x in jw])
J=set(tuple(round(x,3) for x in p) for p in skinpts(o,'SKM_Bear_Animations','BearGrizzly','Jaw_M',.5))
for p in me.polygons:
    c=np.mean([px[int(uv[l].uv.y%1*(h-1)),int(uv[l].uv.x%1*(w-1))][:3] for l in p.loop_indices],0); hh,ss,vv=colorsys.rgb_to_hsv(*c); r=(hh<.04 or hh>.9) and ss>.35
    K=[tuple(round(x,3) for x in o.matrix_world@me.vertices[v].co) for v in p.vertices]
    if r and (sum((Vector(k)-hd).length for k in K)/len(K))<4: red.add(p.index)
    for a,b_ in zip(K,K[1:]+K[:1]): E[tuple(sorted((a,b_)))].append(p.index)
print('Z red',len(red)); L=[e for e,f in E.items() if any(q in red for q in f) and (len(f)==1 or not all(q in red for q in f))]
P_=sorted({k for e in L for k in e},key=lambda k:(k in J,k[1])); print('Z lip',len(L))
for k in P_: print('Z','LOW' if k in J else 'UP ',k)
co=np.array([tuple(o.matrix_world@v.co) for v in me.vertices])
U=[(-.264,-4.458,3.772),(-.333,-4.724,3.923),(-.408,-5.039,4.119),(-.665,-5.127,4.272),(-.882,-4.955,4.129),(-.852,-4.632,3.934),(-.831,-4.357,3.784)]; D=[(-.267,-4.384,3.643),(-.331,-4.476,3.071),(-.569,-4.443,3.043),(-.804,-4.392,3.081),(-.808,-4.288,3.655)]
print('ZZ',json.dumps({'U':[int(np.argmin(((co-p)**2).sum(1))) for p in U],'D':[int(np.argmin(((co-p)**2).sum(1))) for p in D]}))
