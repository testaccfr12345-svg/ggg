# head of models.json: how to read it, and ready arrangements (which model stands where). python about.py
# (needs no Blender, takes no time)
import fcntl, json, os
OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); MF = OUT + '/models.json'; WORK = os.environ.get('HIT_WORK_MONEY', '/tmp/claude-0/s/397983799441/scratchpad/work_models/money')
lock = open(WORK + '/models.lock', 'w'); fcntl.flock(lock, fcntl.LOCK_EX)      # until this program ends
d = json.load(open(MF))
for m in d['models']:      # entries of the first evening: old names of the picture sets
    for h in m['meshes'].values():
        if h.get('set') and not h['set'].startswith(('MN_', 'M1T_')): h['set'] = 'MN_' + h['set']
    m['textures'] = sorted({h['set'] for h in m['meshes'].values() if h.get('set')}); m.setdefault('kind', m['attributes'].get('Kind', ''))
    m['colliders'] = [{'at': c.get('at') or c['position'], 'size': c['size'], 'yaw': c.get('yaw', 0)} for c in m['colliders']]
    for s in m['textures']:
        if s.startswith('MN_'): d['sets'][s] = {k: f'tex/{s}_{k}.png' for k in 'CNRM' if os.path.exists(f'{OUT}/tex/{s}_{k}.png')}
d = {'set': 'money', 'about': {
    'units': 'studs, y up, front of furniture and machines = +z. A man is 5 high. All numbers belong to the pivot (0, 0, 0) of the model',
    'meshes': 'part.CFrame = model.CFrame * CFrame.new(offset). set = pictures MN_<set>_C, _N, _R in the table of assets. color / material / transparency = part without a picture. glow = screens, glass: SmoothPlastic with the picture, bright (or a SurfaceGui with LightInfluence 0)',
    'hinges': 'kind turn: degrees about axis at the point at; slide: studs along axis; open = [shut, open], 0 = the way it was built; `with` = meshes that go along; swing, spin (speed = degrees a second), dial (step = degrees per number), scale',
    'colliders': 'boxes {at, size, yaw}. A door leaf has its own box in hinges[].collider',
    'catalog': 'catalog.json beside this file = the same models in the form of arena/ch1/build/data/catalog.json (K.finished, Map:put)',
    'names': 'in the table of assets as <name>, <name>/<mesh>, pictures MN_*. After a change: python3 arena/ch1/tools/models.py register money. In a map: K.prop(name) or M:prop(name, place)'},
    'sets': d['sets'], 'models': d['models'], 'groups': {}, 'arrangements': {
    'counting room': [['FoldingTable', 0, 0, 0, 0], ['CashTable', 0, 2.45, 0, 0], ['MoneyCounter', .35, 2.45, -.55, 0], ['FoldingTable', -6.6, 0, -.6, 90], ['CashBlock', -6.6, 2.45, -1.6, 90], ['CashStack', -6.5, 2.45, 1.1, 20], ['CashTote', 5.0, 0, -1.4, -24], ['CashTote', 5.4, 0, 2.2, 75], ['MoneyBagOpen', 2.4, 0, 3.4, 24]],
    'safe': [['SafeBig', 0, 0, 0, 0], ['CashSafe', 0, 0, 0, 0]],
    'office desk': [['OfficeDesk (set house)', 0, 0, 0, 0], ['CrtMonitor', -1.7, 2.89, -.35, 12], ['Keyboard', -1.6, 2.89, .85, 6], ['Mouse', -.45, 2.89, .85, 0], ['Ledger', 1.2, 2.89, .5, -8]],
    'steel door': [['MoneyDoor', 0, 0, 0, 0], ['Keypad', 5.35, 3.7, .4, 0]],
    'garage entry': [['BarrierArm', 0, 0, 0, 0], ['TicketMachine', -3.2, 0, 2.4, 0]],
    'church arcade': [['ChurchColumn', -5.5, 0, 0, 0], ['ChurchColumn', 5.5, 0, 0, 0], ['ChurchArch', 0, 11.45, 0, 0]],
    'bell': [['BellGable', 0, 0, 0, 0], ['ChurchBell', 0, 5.35, 0, 0]],
    'altar': [['ChurchAltar', 0, 0, 0, 0], ['AltarCandle', -2.6, 3.38, 0, 0], ['AltarCandle', 2.6, 3.38, 0, 0], ['AltarCross', 0, 3.38, -.6, 0]],
    'lock game': [['LockCut', 0, 0, 0, 0], ['TensionTool', -1.12, -.52, .04, 0], ['LockPick', -.62, -.5, .03, 0]]}}
GROUP = {'garage': 'Garage Wheel Barrier Ticket Exit Tube Ceil Pipe Stair Covered ShopTrolley Paint Oil Skid', 'church': 'Church Bell Confession Altar Floor CandleRow Votive Candelabra', 'laundry': 'Washer Dryer Ironing Coat Laundry WetFloor', 'locks': 'Lock Padlock Tension DoorKey'}
for m in d['models']:
    m['group'] = next((g for g, w in GROUP.items() if m['name'].startswith(tuple(w.split()))), 'money house'); d['groups'].setdefault(m['group'], []).append(m['name'])
d['models'].sort(key=lambda m: (m['group'], m['name'])); used = {s for m in d['models'] for s in m['textures']} | {'MN_Screens'}; d['sets'] = {s: k for s, k in sorted(d['sets'].items()) if s in used}
json.dump(d, open(MF + '.about', 'w'), indent=1); os.replace(MF + '.about', MF)
# the same models in the form of build/data/catalog.json, so that K.finished() and Map:put() of a map step can use them at once
SOLID = {'concrete': 'Concrete', 'stone': 'Slate', 'wood': 'Wood', 'cloth': 'Fabric', 'cardboard': 'Cardboard', 'plastic': 'Plastic', 'bag': 'Fabric', 'cash': 'Fabric', 'candle': 'Metal', 'glass': 'Glass'}; MAT = {'MN_Cash': 'Fabric', 'MN_Goods': 'Wood', 'MN_ChurchWood': 'Wood', 'MN_ChurchDoor': 'Wood', 'MN_ChurchStone': 'Slate', 'MN_Concrete': 'Concrete', 'MN_Marks': 'Concrete', 'MN_Bag': 'Fabric', 'MN_Tarp': 'Fabric', 'MN_ChurchGlass': 'Glass', 'MN_Screens': 'Glass'}; cat = {}
for m in d['models']:
    ms = {}
    for n, h in m['meshes'].items():
        if h.get('set'): q = {'set': h['set'], 'mat': MAT.get(h['set'], SOLID.get(m['kind'], 'Metal'))}
        else: q = {'mat': h.get('material', 'SmoothPlastic'), 'col': h.get('color', [120, 120, 120])}
        if h.get('alpha'): q['alpha'] = True; q['tr'] = .02
        if h.get('transparency'): q['tr'] = h['transparency']
        ms[n] = q
    e = {'meshes': ms}
    if m['colliders']: e['solid'] = [{k: v for k, v in c.items() if k != 'yaw' or v} for c in m['colliders']]; e['solidMat'] = SOLID.get(m['kind'], 'Metal')
    if m['attributes']: e['attr'] = {k: v for k, v in m['attributes'].items() if not isinstance(v, list)}
    t = [q for q in m['tags'] if q in ('Q2', 'Q3')]
    if t: e['tag'] = t[0]
    if m['castShadow']: e['shadow'] = True
    cat[m['name']] = e
json.dump(cat, open(OUT + '/catalog.json', 'w'), indent=1); print('models', len(d['models']), 'triangles', sum(m['triangles'] for m in d['models']), 'sets', len(d['sets']))
