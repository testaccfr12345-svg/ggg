"""credits.py: writes ../../CREDITS_square.md out of what the model files really use"""
import glob, os, re
from atlas import SRC, OUT
t = ''.join(open(f).read() for f in glob.glob(os.path.dirname(os.path.abspath(__file__)) + '/*.py') if not f.endswith(('get.py', 'credits.py')))
import ph_jobs
OWN = {'lime', 'avocado', 'lemon', 'apple', 'pomegranate', 'potato', 'onion', 'pot', 'aloe', 'basket', 'basket2', 'notepads', 'frame_white2'}   # words we use for things of our own
used = {a for k, a in ph_jobs.ASSET.items() if k not in OWN and re.search(rf"'{k}'", t)}
surf = sorted(n for n in os.listdir(SRC + '/pht') if re.search(rf"['\"(]{n}['\"]", t.replace(open(os.path.dirname(os.path.abspath(__file__)) + '/atlas.py').read(), '')))
acg = sorted(n for n in os.listdir(SRC + '/acg') if n in t)
o = ['# Credits: model set "square" (square, roofs, hideout, small things)', '', 'Everything in `models/square` was modelled and painted by us with the scripts in `models/square/make`, except the parts below. All of them are CC0 1.0 (public domain, free for games that earn money, no credit needed). Read on 28 December 2026.', '', 'Licences: Poly Haven https://polyhaven.com/license · ambientCG https://docs.ambientcg.com/license/', '', '## Poly Haven, models (reduced, names of makers painted over, sizes in studs)']
o += [f'- {n}: https://polyhaven.com/a/{n}, CC0 1.0' for n in sorted(used | {'jacaranda_tree'})] + ['', '(`jacaranda_tree`: only its leaf pictures.)', '', '## Poly Haven, surfaces (mixed into our own pictures)'] + [f'- {n}: https://polyhaven.com/a/{n}, CC0 1.0' for n in surf] + ['', '## ambientCG, surfaces and leaves'] + [f'- {n}: https://ambientcg.com/a/{n}, CC0 1.0' for n in acg] + ['', '## Fonts (only as painted letters in pictures)', '- Liberation Serif Bold, for the one headline of the newspaper on the board: https://github.com/liberationfonts/liberation-fonts, SIL Open Font License 1.1 (pictures made with it are free)', '', 'No brand, no readable real name, no picture of another game.', '']
open(os.path.dirname(OUT) + '/CREDITS_square.md', 'w').write('\n'.join(o)); print(len(used), 'models', len(surf), 'surfaces', len(acg), 'ambientCG'); print(sorted(used)); print(surf, acg)
