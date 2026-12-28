# head of models.json, ready arrangements, and catalog.json = the same models in the form of build/data/catalog.json (K.finished, Map:put). python cat.py
from mk import *
d = manifest()
d = {'set': 'm4', 'about': {
    'units': 'studs, y up. Cars: front = -z, middle on the ground. Things and furniture look to +z, back of wall things at z 0. A man is 5 high',
    'meshes': 'part.CFrame = model.CFrame * CFrame.new(offset). set = pictures <set>_C, _N, _R in the table of assets. color / material / transparency = part without a picture. alpha = picture with holes',
    'hinges': 'kind turn: degrees about axis at the point at; slide: studs along axis; open = [shut, open], 0 = as built; with = meshes that go along; swing, spin (degrees a second), dial (degrees per step)',
    'flash': 'cars: HeadL HeadR to Neon + the two head lights, Blink to Neon (four orange lamps), 0.18 s on, 0.22 s off. Wait for nothing: they are own meshes in every car of this set',
    'steam': 'points.steam = middle of the grille; own Bonnet (driving versions and HerCar) goes up 8 to 14 degrees when the radiator is out',
    'points': 'places in the space of the model: seat, driver, wiper, dash, exhaust, slot ...',
    'catalog': 'catalog.json beside this file = the same models in the form of arena/ch1/build/data/catalog.json'},
    'sets': d['sets'], 'arrangements': {
        'booth': [['GarageBooth', 0, 0, 0, 0], ['BoothCounter', 0, .2, 2.55, 0], ['BoothStool', -.9, .2, .5, 0], ['BoothHeater', -3.3, .2, .4, 90], ['KeyBoard12', -1.4, 5.1, -3.72, 0], ['BoothClock', 2.9, 7.2, -3.72, 0], ['GarageKey2', -2.078, 5.76, -3.485, 0], ['GarageKey5', -.722, 5.76, -3.485, 0], ['GarageKey8', -2.078, 4.742, -3.485, 0], ['GarageKey11', -.722, 4.742, -3.485, 0]],
        'exit': [['GarageStair', 0, 0, 0, 0], ['GarageLanding', 0, 6, -7.8, 0], ['GarageStair', 0, 6, -15.6, 0]],
        'coin light': [['CoinBox', 0, 3.2, 0, 0], ['AltarSpot', 0, 8.4, 0, 0]]}, 'models': d['models']}
save_manifest(d)
SOLID = {'concrete': 'Concrete', 'wood': 'Wood', 'cloth': 'Fabric', 'glass': 'Glass', 'paper': 'Cardboard', 'chair': 'Fabric'}; cat = {}
for m in d['models']:
    ms = {}
    for n, h in m['meshes'].items():
        q = {'set': h['set'], 'mat': SOLID.get(m['kind'], 'Metal') if not h.get('alpha') else 'SmoothPlastic'} if h.get('set') else {'mat': h.get('material', 'SmoothPlastic'), 'col': h.get('color', [120] * 3)}
        if h.get('alpha'): q['alpha'] = True; q['tr'] = .02
        if h.get('transparency'): q['tr'] = h['transparency']
        ms[n] = q
    e = {'meshes': ms}
    if m['colliders']: e['solid'] = [{k: v for k, v in c.items() if k != 'yaw' or v} for c in m['colliders']]; e['solidMat'] = SOLID.get(m['kind'], 'Metal')
    a = {k: v for k, v in m['attributes'].items() if not isinstance(v, list) and k not in ('Kind', 'Wedge')}
    if a: e['attr'] = a
    if m['castShadow']: e['shadow'] = True
    t = [q for q in m['tags'] if q in ('Q2', 'Q3')]
    if t: e['tag'] = t[0]
    cat[m['name']] = e
json.dump(cat, open(OUT + '/catalog.json', 'w'), indent=1); print('models', len(d['models']), 'triangles', sum(m['triangles'] for m in d['models']), 'sets', len(d['sets']))
