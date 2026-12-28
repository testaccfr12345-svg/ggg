# head of models.json (how to read it, ready arrangements) and catalog.json (the form of build/data/catalog.json for K.finished and Map:put). ./run.sh about5.py
from kit import *
d = manifest(); SOLID = {'cloth': 'Fabric', 'cardboard': 'Cardboard', 'wood': 'Wood', 'stone': 'Slate', 'glass': 'Glass', 'plastic': 'Plastic'}
MAT5 = {'P5_Paper': 'Fabric', 'P5_Wood': 'Wood', 'P5_Beam': 'Wood', 'P5_Front': 'Wood', 'P5_Plastic': 'Plastic', 'P5_NamePainted': 'Concrete', 'P5_NameHalf': 'Concrete', 'P5_NameReadable': 'Concrete'}
d = {'set': 'm5', 'about': {
    'units': 'studs, y up, front of furniture and machines = +z. A man is 5 high. All numbers belong to the pivot (0, 0, 0) of the model',
    'meshes': 'part.CFrame = model.CFrame * CFrame.new(offset). set = pictures P5_<set>_C, _N, _R. color / material / transparency = part without a picture. alpha = picture with transparency',
    'hinges': 'like models/money: turn (degrees about axis at the point at), slide (studs along axis), swing (degrees to both sides), spin (speed = degrees a second), open = [shut, open], 0 = the way it was built; `with` = meshes that go along',
    'either': 'only one of these meshes may be there',
    'blue': 'press, name on the wall and on the shop, drying rack, ink tins: all out of one tin of blue. Nothing else in the house should have it'},
    'sets': d['sets'], 'models': d['models'], 'groups': {}, 'arrangements': {
    'name wall': [['NameWall', 0, 1.6, 0, 0]], 'paper under plastic': [['PaperPallet', 0, 0, 0, 0], ['PlasticCover', 0, 0, 0, 0]],
    'climb to a roof 20 high': [['DrainFoot', 0, 0, 0, 0], ['DrainPipe', 0, 1.6, 0, 0], ['DrainPipe', 0, 11.6, 0, 0, 'cut or sink the last one'], ['DrainTop', 0, 18.2, 0, 0]],
    'beam frame of the press room': [['BeamBlackPost', -9.4, 0, 0, 0], ['BeamBlackPost', 9.4, 0, 0, 0], ['BeamBlack20', 0, 20, 0, 0], ['BeamBlackBrace', -8.85, 18.75, 0, 0], ['BeamBlackBrace', 8.85, 18.75, 0, 180]],
    'letters': [['TypeCabinet', 0, 0, 0, 0], ['ImposingTable', 7.5, 0, 0, 0], ['TypeCase', 8.7, 3.0, 0, 8]]}}
SPOTS = {'PressOld': {'use': [-1.35, 4.2, 2.6], 'sound': [0, 3, 0], 'man': [-.9, .7, 2.9], 'sheet': [-5.6, 3.9, 0]}, 'MainSwitch': {'hand': [0, 1.0, 1.19]}, 'PistolCase': {'gun': [0, .2, -.38], 'gunEmpty': [0, .2, .46]}, 'LampPress': {'push': [0, -11.6, 1.5]},
         'EnvelopeShelf': {'printShop': [0, 3.1, 1.4], 'garage': [2.32, 3.1, 1.4]}, 'WallPhone': {'hand': [0, .62, .7]}, 'CameraBox': {'use': [0, 0, .9]}, 'NameWall': {'wipe': [0, 2.6, .4]}, 'DrainPipe': {'hold1': [0, 1, .85], 'hold2': [0, 3.2, .85], 'hold3': [0, 6, .85], 'hold4': [0, 8.4, .85]},
         'Skylight': {'jump': [0, 1.2, 2.0]}, 'ShopFrontWhite': {'door': [6.25, 3.6, 1.2]}}
for m in d['models']:
    if m['name'] == 'NameWall': m['either'] = ['Painted', 'Half', 'Readable']
    m.update({k: {'spots': v} for k, v in SPOTS.items()}.get(m['name'], {}))
    d['groups'].setdefault(m.get('group', 'print shop'), []).append(m['name'])
save_manifest(d); cat = {}
for m in d['models']:
    if m.get('planned'): continue
    ms = {}
    for n, h in m['meshes'].items():
        if h.get('set'): q = {'set': h['set'], 'mat': MAT5.get(h['set'], SOLID.get(m['kind'], 'Metal'))}
        elif h.get('material') == 'Neon': q = {'neon': h['color']}
        else: q = {'mat': h.get('material', 'SmoothPlastic'), 'col': h.get('color', [120, 120, 120])}
        if h.get('alpha'): q['alpha'] = True; q['tr'] = .02
        if h.get('transparency'): q['tr'] = h['transparency']
        ms[n] = q
    e = {'meshes': ms}
    if m['colliders']: e['solid'] = [{k: v for k, v in c.items() if k != 'yaw' or v} for c in m['colliders']]; e['solidMat'] = SOLID.get(m['kind'], 'Metal')
    if m['attributes']: e['attr'] = {k: v for k, v in m['attributes'].items() if not isinstance(v, list)}
    if m['castShadow']: e['shadow'] = True
    if m['attributes'].get('DoubleSided'): e['double'] = True
    cat[m['name']] = e
json.dump(cat, open(OUT + '/catalog.json', 'w'), indent=1); print('models', len(d['models']), 'triangles', sum(m.get('triangles', 0) for m in d['models']), 'sets', len(d['sets']))
