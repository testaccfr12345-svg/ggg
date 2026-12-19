import numpy as np, json, base64, struct
V=np.load('V2.npy'); N=np.load('N.npy'); W=np.load('W.npy'); h=json.load(open('hum.json')); g=json.load(open('groups.json'))
B=h['bones']; P=h['par']; piv=h['piv']
MAT={'skin':'SmoothPlastic','shirt':'Fabric','pants':'Fabric','shoes':'SmoothPlastic','hair':'Fabric','brow':'Fabric','sclera':'SmoothPlastic','iris':'SmoothPlastic','pupil':'SmoothPlastic'}
blob=bytearray(); meta=[]
for name,fs in g['groups'].items():
    tri=[]
    for f in fs:
        tri.append([f[0],f[1],f[2]])
        if len(f)==4: tri.append([f[0],f[2],f[3]])
    used=sorted(set(i for t in tri for i in t)); m={v:i for i,v in enumerate(used)}
    for i in used:
        p=np.round(V[i]*8000).astype(int); n=np.round(N[i]*127).astype(int)
        w=W[i]; top=np.argsort(-w)[:3]; ww=w[top]; ww=ww/ww.sum(); q=np.round(ww*255).astype(int); q[0]+=255-q.sum()
        blob+=struct.pack('<hhhbbbBBBBBB',*p,*n,*top,*q)
    for t in tri: blob+=struct.pack('<HHH',*[m[i] for i in t])
    meta.append((name,len(used),len(tri),g['col'][name],MAT[name]))
dom=W.argmax(1)
def box(names):
    idx=[i for f in g['groups']['skin']+g['groups']['shirt']+g['groups']['pants']+g['groups']['shoes']+g['groups']['hair'] for i in f if B[dom[i]] in names]
    p=V[idx]; mn,mx=p.min(0),p.max(0); return (mn+mx)/2,(mx-mn)
hb=[('HeadHitbox',['Head','Neck']),('TorsoHitbox',['Chest','Hips']),('LArmHitbox',['UpperArmL','LowerArmL','HandL']),('RArmHitbox',['UpperArmR','LowerArmR','HandR']),('LLegHitbox',['UpperLegL','LowerLegL','FootL']),('RLegHitbox',['UpperLegR','LowerLegR','FootR'])]
L=['return {']
L.append('\tbones = { %s },'%', '.join('"%s"'%b for b in B))
L.append('\tpar = { %s },'%', '.join(str(p+1) for p in P))
L.append('\tpiv = { %s },'%', '.join('Vector3.new(%.4f, %.4f, %.4f)'%tuple(piv[b]) for b in B))
L.append('\tgroups = {')
for n,nv,nt,c,mat in meta: L.append('\t\t{ name = "%s", nv = %d, nt = %d, color = Color3.new(%.3f, %.3f, %.3f), material = Enum.Material.%s },'%(n,nv,nt,*c,mat))
L.append('\t},')
L.append('\thit = {')
for n,names in hb:
    c,s=box(names); L.append('\t\t{ name = "%s", pos = Vector3.new(%.3f, %.3f, %.3f), size = Vector3.new(%.3f, %.3f, %.3f) },'%(n,*c,*s))
L.append('\t},')
L.append('\tdata = "%s",'%base64.b64encode(bytes(blob)).decode())
L.append('}')
open('HumanData.lua','w').write('\n'.join(L)+'\n')
print(len(blob), sum(x[1] for x in meta), sum(x[2] for x in meta))
print('\n'.join(L[:5+len(meta)+len(hb)+3])[:3000])
