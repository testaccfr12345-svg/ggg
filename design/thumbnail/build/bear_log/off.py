import sys,struct,json,numpy as np
sys.path.insert(0,'/tmp/claude-0/s/349205597810/scratchpad/tn')
import rb_at as rb
K,P_,PA=rb.load('/home/user/roblox-test/places/TheHorizonGame.rbxl');CH={}
for c,p in PA.items():CH.setdefault(p,[]).append(c)
def attrs(b):
    b=b.encode('latin1') if isinstance(b,str) else b;o={}
    if len(b)<4:return o
    n,=struct.unpack_from('<I',b,0);q=4
    for _ in range(n):
        l,=struct.unpack_from('<I',b,q);k=b[q+4:q+4+l].decode();q+=4+l;t=b[q];q+=1
        if t==2:l,=struct.unpack_from('<I',b,q);o[k]=b[q+4:q+4+l].decode('utf8','replace');q+=4+l
        elif t==3:o[k]=bool(b[q]);q+=1
        elif t==5:o[k],=struct.unpack_from('<f',b,q);q+=4
        elif t==6:o[k],=struct.unpack_from('<d',b,q);q+=8
        elif t==0x14:
            p=struct.unpack_from('<3f',b,q);q+=12;i=b[q];q+=1
            if i==0:R=np.frombuffer(b,'<f4',9,q).reshape(3,3);q+=36
            else:R=rb.rid(i)
            M=np.eye(4);M[:3,:3]=R;M[:3,3]=p;o[k]=M.tolist()
        else:o['?']=t;break
    return o
def path(k):
    s=[]
    while k in P_:s.append(P_[k].get('Name','?'));k=PA.get(k,-1)
    return '/'.join(reversed(s))
R={}
for k in K:
    if K[k]=='MeshPart' and 'AvatarParts' in path(k):
        a=attrs(P_[k].get('AttributesSerialize',b''));p=path(k).split('AvatarParts/')[1];R[p]=dict(host=a.get('Host'),off=a.get('Offset'));m=a.get('Offset');print(p,'|',a.get('Host'),'|',np.round(np.array(m)[:3,3],3).tolist() if m else None,'turned' if m and not np.allclose(np.array(m)[:3,:3],np.eye(3),atol=.02) else '',[x for x in a if x not in('Host','Offset')])
json.dump(R,open('/tmp/claude-0/s/349205597810/scratchpad/tn/offsets.json','w'))
