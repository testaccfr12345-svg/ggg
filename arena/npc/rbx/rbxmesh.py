import struct, sys
def load(path):
    d=open(path,'rb').read()
    nl=d.index(b'\n'); ver=d[:nl].decode(); p=nl+1
    if ver.startswith('version 4') or ver.startswith('version 5'):
        hs,lodtype,nv,nf,nlod,nb,bnl,nsub,nhq,_=struct.unpack('<HHIIHHIHBB',d[p:p+24]); p+=hs
        vs=40
    elif ver.startswith('version 3'):
        hs,vs,fs,ls,nlod,nv,nf=struct.unpack('<HBBHHII',d[p:p+16]); p+=hs
    elif ver.startswith('version 2'):
        hs,vs,fs,nv,nf=struct.unpack('<HBBII',d[p:p+12]); p+=hs; nlod=0
    V=[];N=[];UV=[]
    for i in range(nv):
        x,y,z,nx,ny,nz,u,v=struct.unpack('<8f',d[p:p+32]); p+=vs
        V.append((x,y,z)); N.append((nx,ny,nz)); UV.append((u,v))
    if ver.startswith('version 4') or ver.startswith('version 5'):
        if nb: p+=nv*8
    F=[]
    for i in range(nf):
        F.append(struct.unpack('<3I',d[p:p+12])); p+=12
    lods=[]
    if nlod:
        lods=list(struct.unpack('<%dI'%nlod,d[p:p+4*nlod]))
    if len(lods)>=2: F=F[lods[0]:lods[1]]
    return ver,V,N,UV,F
if __name__=='__main__':
    for f in sys.argv[1:]:
        ver,V,N,UV,F=load(f)
        xs=[v[0] for v in V]; ys=[v[1] for v in V]; zs=[v[2] for v in V]
        print(f,ver,len(V),len(F),'bbox',(round(min(xs),2),round(max(xs),2)),(round(min(ys),2),round(max(ys),2)),(round(min(zs),2),round(max(zs),2)))
