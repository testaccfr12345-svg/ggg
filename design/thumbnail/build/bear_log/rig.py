def readskin(i):
    d=open(f'{D}m/{i}.bin','rb').read();p=d.index(b'\n')+1
    while p<len(d):
        ty=d[p:p+8].rstrip(b'\0');ver,sz=struct.unpack_from('<II',d,p+8)
        if ty==b'SKINNING':
            q=p+16;n,=struct.unpack_from('<I',d,q);q+=4;sk=np.frombuffer(d,'u1',n*8,q).reshape(n,8);q+=n*8;nb,=struct.unpack_from('<I',d,q);q+=4;bo=[]
            for b in range(nb):bo.append(struct.unpack_from('<IHHf12f',d,q));q+=60
            ts,=struct.unpack_from('<I',d,q);q+=4;tb=d[q:q+ts];q+=ts;ns,=struct.unpack_from('<I',d,q);q+=4;su=[]
            for s in range(ns):su.append(struct.unpack_from('<5I26H',d,q));q+=72
            nms=[tb[b[0]:tb.index(b'\0',b[0])].decode() for b in bo];par=[b[1] if b[1]!=65535 else -1 for b in bo];pos=np.array([b[13:16] for b in bo]);W=np.zeros((n,nb))
            for s in su:
                for k in range(s[2],s[2]+s[3]):
                    for j in range(4):
                        if sk[k,4+j]:W[k,s[5+sk[k,j]]]+=sk[k,4+j]/255
            return nms,par,pos,W/np.maximum(W.sum(1,keepdims=True),1e-6)
        p+=16+sz
def pose_mesh(o,i,pose):
    """pose: bone -> (x,y,z) degrees around the bone, in the animal's own axes (x right, y up, -z forward)"""
    nms,par,pos,W=readskin(i);nb=len(nms);M=np.zeros((nb,4,4))
    for b in range(nb):
        e=pose.get(nms[b],(0,0,0));c=V(pos[b]);L=np.array(TR(c)@(RY(e[1])@RX(e[0])@RZ(e[2]))@TR(-c));M[b]=(M[par[b]]@L) if par[b]>=0 else L
    global RIGM
    me=o.data;V0=_mc[i][0];ext=np.array([v_.co for v_ in me.vertices]);n=len(ext)
    mn,mx=V0.min(0),V0.max(0);en,ex=ext.min(0),ext.max(0);sc=(mx-mn)/(ex-en)
    from scipy.spatial import cKDTree
    vv=(ext-en)*sc+mn;dd,ix=cKDTree(V0).query(vv);print('RIG fit',round(float(dd.max()),4),len(V0),n)
    RIGM=({nms[b]:M[b].copy() for b in range(nb)},mn,sc,en)
    w=W[ix];h=np.c_[vv,np.ones(n)];out=np.einsum('vb,bij,vj->vi',w,M,h)[:,:3];out=(out-mn)/sc+en
    me.vertices.foreach_set('co',out.astype('f4').ravel());me.update();return {nms[b]:((M[b]@np.r_[pos[b],1])[:3]-mn)/sc+en for b in range(nb)}
