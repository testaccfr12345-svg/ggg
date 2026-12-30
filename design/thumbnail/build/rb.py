import struct,zstandard,numpy as np,pickle,sys
Z=zstandard.ZstdDecompressor()
def lz4(src,size):
    dst=bytearray();i=0;n=len(src)
    while i<n:
        t=src[i];i+=1;l=t>>4
        if l==15:
            while True:
                b=src[i];i+=1;l+=b
                if b!=255:break
        dst+=src[i:i+l];i+=l
        if i>=n:break
        o=src[i]|(src[i+1]<<8);i+=2;m=t&15
        if m==15:
            while True:
                b=src[i];i+=1;m+=b
                if b!=255:break
        m+=4;s=len(dst)-o
        if o>=m:dst+=dst[s:s+m]
        else:
            for k in range(m):dst.append(dst[s+k])
    return bytes(dst)
def chunks(d):
    p=32
    while p<len(d):
        nm=d[p:p+4];c,u=struct.unpack_from('<II',d,p+4);p+=16
        if c==0:b=d[p:p+u];p+=u
        else:
            r=d[p:p+c];p+=c;b=Z.decompress(r,max_output_size=u) if r[:4]==b'\x28\xb5\x2f\xfd' else lz4(r,u)
        yield nm,b
        if nm==b'END\0':break
def be(b,q,n):return np.frombuffer(b,np.uint8,4*n,q).reshape(4,n).T.copy().view('>u4').ravel().astype(np.uint32)
def i32(b,q,n):v=be(b,q,n);return ((v>>1).astype(np.int64)^-(v&1).astype(np.int64))
def f32(b,q,n):v=be(b,q,n);return ((v>>1)|((v&1)<<31)).astype(np.uint32).view(np.float32)
AX=np.array([[1,0,0],[0,1,0],[0,0,1],[-1,0,0],[0,-1,0],[0,0,-1]],float)
def rid(i):i-=1;x=AX[i//6];y=AX[i%6];return np.stack([x,y,np.cross(x,y)],1)
def cfs(b,q,n):
    R=[]
    for _ in range(n):
        t=b[q];q+=1
        if t==0:R.append(np.frombuffer(b,'<f4',9,q).reshape(3,3));q+=36
        else:R.append(rid(t))
    p=np.stack([f32(b,q+4*n*k,n) for k in range(3)],1);return [np.block([[r,p[i][:,None]],[np.zeros((1,3)),np.ones((1,1))]]) for i,r in enumerate(R)],q+12*n
def load(path):
    C={};K={};P={};PA={};SS=[]
    for nm,b in chunks(open(path,'rb').read()):
        if nm==b'SSTR':
            n=struct.unpack_from('<I',b,4)[0];q=8
            for _ in range(n):q+=16;l=struct.unpack_from('<I',b,q)[0];q+=4;SS.append(b[q:q+l]);q+=l
        elif nm==b'INST':
            c,l=struct.unpack_from('<iI',b,0);cn=b[8:8+l].decode();q=9+l;n=struct.unpack_from('<I',b,q)[0];ids=np.cumsum(i32(b,q+4,n)).tolist();C[c]=(cn,ids)
            for r in ids:K[r]=cn;P[r]={}
        elif nm==b'PROP':
            c,l=struct.unpack_from('<iI',b,0);pn=b[8:8+l].decode();q=8+l;t=b[q];q+=1;cn,ids=C[c];n=len(ids);v=None
            if t==1:
                if pn in('Source','AttributesSerialize') and cn not in('ModuleScript',):continue
                v=[]
                for _ in range(n):
                    L=struct.unpack_from('<I',b,q)[0];q+=4;v.append(b[q:q+L]);q+=L
                if pn not in('PhysicsData','MeshData','ChildData','SmoothGrid','AttributesSerialize','Tags'):v=[x.decode('utf8','replace') for x in v]
            elif t==2:v=[bool(x) for x in b[q:q+n]]
            elif t==3:v=i32(b,q,n).tolist()
            elif t==4:v=f32(b,q,n).tolist()
            elif t==0xC or t==0xE:v=list(np.stack([f32(b,q+4*n*k,n) for k in range(3)],1))
            elif t==0x10:v,_=cfs(b,q,n)
            elif t==0x12:v=be(b,q,n).tolist()
            elif t==0x13:v=np.cumsum(i32(b,q,n)).tolist()
            elif t==0x1A:v=list(np.frombuffer(b,np.uint8,3*n,q).reshape(3,n).T/255.)
            elif t==0x1C:v=[SS[i] for i in be(b,q,n)]
            elif t==0x22:
                s=i32(b,q,n);q+=4*n;m=struct.unpack_from('<I',b,q)[0];q+=4;u=[]
                for _ in range(m):L=struct.unpack_from('<I',b,q)[0];q+=4;u.append(b[q:q+L].decode());q+=L
                it=iter(u);v=[next(it) if x==1 else '' for x in s]
            if v is None:continue
            for r,x in zip(ids,v):P[r][pn]=x
        elif nm==b'PRNT':
            n=struct.unpack_from('<I',b,1)[0];a=np.cumsum(i32(b,5,n)).tolist();e=np.cumsum(i32(b,5+4*n,n)).tolist();PA=dict(zip(a,e))
    return K,P,PA
if __name__=='__main__':
    import time;t=time.time();K,P,PA=load(sys.argv[1]);pickle.dump((K,P,PA),open(sys.argv[2],'wb'),4);print(len(K),round(time.time()-t,1),'s')
