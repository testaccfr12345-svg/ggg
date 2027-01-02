"""how to use the set: goes into models.json as "about" """
ABOUT = {
 'units': 'studs, y up, +z = front (towards the room, towards the one who looks). A man is 5 high. 10 studs = 3 m',
 'place': 'K.model(name) puts every mesh where it belongs; 0,0,0 of the file is the pivot, see "pivot" of each model. K.skin(part, meshes[x].set) gives it the pictures _C _N _R. "offset" and "size" of a mesh are its middle and its box',
 'sets': 'pictures of a set. Hs_T_... repeat: walls, floors, ceilings (MaterialVariant with StudsPerTile = studs, or meshes that wear them already)',
 'color': 'mesh without set = plain colour, Material and Transparency as given. Neon meshes (Bulb, Glow, Flames, Embers) go dark with the lamp. With set AND color: Part.Color tints the picture',
 'alpha': 'pictures with holes: SurfaceAppearance.AlphaMode = Transparency',
 'colliders': 'simple invisible boxes for walking and bullets, the meshes themselves do not collide. at = middle, size, yaw (degrees round y), pitch (degrees, rises towards -z). mesh = the box moves with this mesh. ramp = one tilted box from low to high, width wide, instead of single steps',
 'hinges': 'turn: turn the mesh (and "with") round "axis" through "at" by open[0]..open[1] degrees. slide: move it along axis by open studs. spin: turns all the time. swing, wind: small movement there and back',
 'hole': 'doors and windows: the hole the wall needs, at = its middle. Walls are 1 thick (ArchDoor 1.5)',
 'lights': 'at = place of the lamp, kind, color, range and bright as start values (bright is relative: 1 = small lamp), angle 0 = PointLight, else SpotLight that looks along aim',
 'breaks': 'what Debris.smash makes of a mesh: glass, lamp, bottle (ceramics)',
 'kind': 'for steps, bullet marks and Material: wood metal stone glass cloth ceramic plastic paper plant',
 'rooms': 'ordinary rooms are 10 high. Doors 4.5 x 7.5 and 8 x 10, windows 4 x 5, 8 x 5, 4 x 8. Stairs: StairWood and StairWoodTurn climb 10, StairStoneFlight 7, StairStoneTurn 14. Map_M6 has floors of 12: StairStoneTurn at scale 6/7, Fireplace at .92',
 'again': 'make/make_all.sh builds everything again: free sources (fetch.py), pictures (paint.py, tiles.py, painter.py), models, contact sheet (look.py), credits'}
if __name__ == '__main__':
    import json, os; from paths import OUT; f = OUT + '/models.json'; d = json.load(open(f)); d['about'] = ABOUT; d['models'] = [m for m in d['models'] if os.path.exists(OUT + '/' + m['file'])]; d = {k: d[k] for k in ('set', 'about', 'surfaces', 'sets', 'models') if k in d}; used = {h.get('set') for m in d['models'] for h in m['meshes'].values()}; d['sets'] = {k: v for k, v in d['sets'].items() if k in used and not k.startswith('Hs_T_')}; open(f, 'w').write(json.dumps(d, indent=1)); print(len(d['models']), 'models,', sum(m['triangles'] for m in d['models']), 'triangles,', len(d['sets']), 'picture sets,', len(d.get('surfaces', {})), 'surfaces')
