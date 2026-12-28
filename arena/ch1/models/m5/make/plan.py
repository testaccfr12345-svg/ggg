#!/usr/bin/env python3
# the plan for the map builder: names, sizes, pivots before the shapes are done (entries with "planned": true; write() replaces them by the real ones)
import json, os
F = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'models.json')
W = 'middle at the wall (+z = room)'; F0 = 'middle of the foot'
P = [  # name, size x y z, pivot, meshes, note
 ('PressOld', (12.6, 7.2, 6.4), F0, 'Frame Flywheel Cylinder Idler Bed Flyer FeedArm Rollers Belt Motor Lever Paper', 'long side along x, the man works at the front (+z). Leave 3 studs free all round, 4 at the front'),
 ('LampPress', (3.2, 12.0, 3.2), 'the ceiling hook, 0 = ceiling', 'Hook Swing Bulb', 'Swing and Bulb turn round (0,0,0), swing 1.85 s'),
 ('PlasticSheet', (8.0, 12.0, .9), 'middle of the upper edge', 'Sheet Batten', 'translucent, hangs from a beam'),
 ('PlasticSlit', (8.0, 12.0, .9), 'middle of the upper edge', 'Left Right Batten', 'two strips with a way through in the middle, wings may turn'),
 ('PlasticCover', (5.0, 4.0, 4.4), F0, 'Sheet', 'painters plastic thrown over a pile of paper, cover'),
 ('MainSwitch', (1.7, 3.6, 1.2), W + ', middle of the box', 'Box Lever Lamp', 'hang the middle 4.2 high; Lever: up = on'),
 ('Skylight', (6.2, 1.4, 8.4), 'middle of the hole, on the roof', 'Frame WingA WingB GlassA GlassB', 'hole 5.2 x 7.4; WingA opens'),
 ('EnvelopeShelf', (8.4, 6.6, 1.4), F0 + ', back at the wall', 'Shelf Envelopes PrintShop Cards', '7 x 5 pigeonholes with names'),
 ('WallPhone', (1.0, 1.7, .6), W, 'Body Handset Cord Dial', 'hang the middle 4.3 high'),
 ('PistolCase', (3.0, .5, 1.9), F0, 'Box Lid Card', 'two places, the right one empty'),
 ('CameraBox', (1.6, 2.2, .7), W, 'Box Door Led LedBad', 'hang the middle 4.2 high'),
 ('DrainPipe', (.7, 10.0, .8), 'foot, at the wall', 'Pipe', 'one length = 10, put them on top of each other'),
 ('DrainFoot', (.7, 1.6, 1.0), 'foot, at the wall', 'Pipe', ''), ('DrainTop', (1.5, 1.8, 1.1), 'foot, at the wall', 'Pipe', 'box under the gutter'),
 ('CalendarFriday', (1.3, 1.9, .06), W, 'Page', 'Fridays 2 9 16 23 crossed out, the 30th empty'), ('CalendarShop', (1.3, 1.9, .06), W, 'Page', 'the own calendar of the shop, stopped on the 9th'),
 ('TypeCabinet', (4.6, 4.4, 2.4), F0, 'Cabinet Drawer', 'cabinet with cases of letters'), ('TypeCase', (3.0, .2, 1.8), F0, 'Case', 'one drawer of letters'),
 ('PaperReam', (1.2, .3, 1.6), F0, 'Ream', ''), ('PaperReams', (2.6, 1.5, 1.8), F0, 'Reams', ''), ('PaperPallet', (4.2, 3.2, 3.4), F0, 'Stack', 'cover'),
 ('PaperRoll', (3.4, 2.2, 2.2), F0, 'Roll', 'lies along x'), ('PaperRolls', (3.6, 3.9, 4.6), F0, 'Rolls', 'three rolls, cover'),
 ('BeamBlack20', (20, 1.3, 1.1), 'middle of the upper side', 'Beam', ''), ('BeamBlack10', (10, 1.3, 1.1), 'middle of the upper side', 'Beam', ''),
 ('BeamBlackPost', (1.6, 18.7, 1.6), F0, 'Post', 'under a beam at 20 high'), ('BeamBlackBrace', (3.2, 3.2, .7), 'inner corner under the beam', 'Brace', ''),
 ('NameWall', (12.4, 5.0, .2), 'foot, at the wall', 'Frame Painted Half Readable', 'show one of the three; foot 1.2 above the ground'),
 ('ShopFrontWhite', (20, 13, 1.6), F0 + ', back at the wall', 'Front Door Glass', 'the front of the shop, +z = street'),
 ('InkCans', (1.8, .9, 1.2), F0, 'Cans', ''), ('DryingRack', (3.6, 5.6, 2.8), F0, 'Rack Sheets', 'rack for wet prints'), ('ImposingTable', (6.0, 2.9, 3.4), F0, 'Table', 'stone table, cover')]
d = json.load(open(F)) if os.path.exists(F) else {'set': 'm5', 'about': {'units': 'studs, y up, front = +z. A man is 5 high. Same form as models/money/models.json', 'state': 'entries with planned: true are not built yet, their numbers are the plan'}, 'sets': {}, 'models': []}
have = {m['name'] for m in d['models'] if not m.get('planned')}
d['models'] = [m for m in d['models'] if not m.get('planned')] + [{'name': n, 'file': n + '.fbx', 'planned': True, 'group': 'print shop', 'size': list(s), 'pivot': p, 'meshes': {q: {} for q in ms.split()}, 'colliders': [], 'hinges': [], 'note': t} for n, s, p, ms, t in P if n not in have]
json.dump(d, open(F, 'w'), indent=1); print(len(d['models']))
