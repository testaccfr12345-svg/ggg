# Two things of the first map that only lacked an own file: trolley and laundry cart. Their pictures are uploaded already (M1T_Small_C/N/R). python reuse.py
from mk import *
SMALL = os.environ.get('HIT_SMALL', '/tmp/claude-0/s/397983799441/scratchpad/hit/m1/build/maps/alley2/things/parts/small.blend')
reset()
with bpy.data.libraries.load(SMALL) as (a, b): b.objects = ['ShopCart', 'LaundryCart']
S = {'set': 'M1T_Small'}
for q in b.objects: bpy.context.scene.collection.objects.link(q)
o = {q.name: q for q in b.objects}; o['ShopCart'].data.transform(Matrix.Rotation(math.pi / 2, 4, 'Z'))
write('ShopTrolley', {'Cart': (o['ShopCart'], S)}, colliders=[((0, 1.6, 0), (1.6, 3.1, 2.9))], tags=['Prop'], attrs={'Kind': 'cart'}, note='along z, the one who pushes stands at the end with the red bar')
write('LaundryCart', {'Cart': (o['LaundryCart'], S)}, colliders=[((0, 1.5, 0), (2.6, 3.0, 1.9))], tags=['cover'], attrs={'Kind': 'cloth'}, note='canvas cart on wheels, full of washing')
with locked(): d = manifest(); d['sets']['M1T_Small'] = {'C': 'asset:M1T_Small_C', 'N': 'asset:M1T_Small_N', 'R': 'asset:M1T_Small_R'}; save_manifest(d)
