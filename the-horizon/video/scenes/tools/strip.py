import struct,sys
sys.path.insert(0,'/home/user/ggg/the-horizon/tools')
import zstandard
from rbxl_read import lz4_block
Z=zstandard.ZstdDecompressor()
d=open('/home/user/roblox-test/base/Base.rbxl','rb').read();o=bytearray(d[:32]);p=32;n=0
while p<len(d):
    nm=d[p:p+4];c,u=struct.unpack_from('<II',d,p+4);e=p+16+(c or u);keep=True
    if nm==b'PROP':
        r=d[p+16:e]
        b=r if c==0 else (Z.decompress(r,max_output_size=u) if r[:4]==b'\x28\xb5\x2f\xfd' else lz4_block(r,u))
        l,=struct.unpack_from('<I',b,4);pn=b[8:8+l]
        if pn in(b'Tags',):keep=False;n+=1
    if keep:o+=d[p:e]
    p=e
    if nm==b'END\0':break
open(S:='/tmp/claude-0/s/616169558719/scratchpad/promo/sc/base2.rbxl','wb').write(o);print('dropped',n,len(o))
