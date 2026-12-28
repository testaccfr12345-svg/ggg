"""writes README.md out of the layout. The words stand here, the numbers come from make.py"""
from pathlib import Path

HEAD = """# Map_Church (M4, beat 4.9 `church`, scene 3 ELENA)
Made by `python3 maps/Map_Church/make.py` (writes layout.json, src/shared/Look/Map_Church.lua, top.png, this file). Build step: `build/55_map_church.lua`. Change numbers only in make.py, words of this page in readme.py.

![plan](top.png)

-z = altar, +x = right hand of the player who comes in. Floor of the church y 0, raised part y 1, porch -0.6, forecourt -2.4, road -3. Inside 40 wide, 80 long, 41 high under the ridge.

**The place.** A parish with one aisle: money was there for the arches on the right only, on the left flat pillars answer them. Everything here costs a coin or was brought by somebody: the lamp on a coin box, the shelf with food people leave for people, the bucket under the leak. No figures, no crosses.
**The way.** Forecourt (gate behind him, van in front of it) > stairs > porch > door > low and dark under the gallery (11 high) > the high nave. From `You1` he sees the one warm lamp through the arches and her back before it; from there the centre aisle goes over patches of moonlight.
**Why she sits there.** Row 3, outer end: the coin box stands beside the end of her pew, she reaches it without getting up, three coins lie ready. Behind her (seen from `YouTalk`) the candles stand left of her head and the lamp right of it. When the lamp goes out the candles are what is left.

## How the mission drives it
| what | how |
|---|---|
| start | `map Map_Church, CHURCH` (he stands at the gate in the rain, van behind him) |
| door | use `door` sets the flag `churchDoor` by itself, both leaves swing in and stay open (Rosa needs them open). Shut again: `flag churchDoor, false` |
| clack, dark | `power coin, off` (flag `dark_coin`), `power coin, on` = light. Works today: both lamps K1 K2 and the glowing glass go out, a dark bulb stays |
| coins | flag `coin1` = the first is gone, `coin3` = the third is gone, `coinStraight` = she pushes the middle one into the line (0.5 s) |
| COIN of the player | use `coin` at the box (from `YouCoin`), or a choice in the scene |
| folder | use `folder`: it is gone afterwards by itself |
| Elena | `sit` on mark `Elena` (pose sit_chair) · turned: same seat, mark `ElenaTurn` (45 degrees left, her head does the other 70: chest and legs stay together) · stands: `ElenaStand` · leaves: `ElenaAisle` or through the row to `ElenaOut`, `ElenaPorch` |
| Rosa | mark `Rosa`: on the porch, close to the step stone. One foot goes on it (top y 0, z 1.3 to 2.7), she is not lower than y -0.6. From `YouTalk` and `YouOut` she stands in the open door |
| van | model `Van` in Moving stands at the gate from the start. Drive.go("Van", "vanArrive") or "vanLeave". Closed: nobody climbs in here. The next part starts under black |
| cameras | mark `CamX` = the eye (its lower side), mark `CamXTo` = what it looks at: `{ "shot", "CamBack", "CamBackTo" }` |
| rain | Graphics.rain as everywhere, inside only the drops on the glass and their shadows on the floor (beams of the map, they move by themselves) |
"""


def write(L, folder):
    n = lambda *v: ", ".join(f"{x:g}" for x in v)
    t = [HEAD, "## Areas\n|name|x|z|y|\n|---|---|---|---|"]
    t += [f"|{a[0]}|{a[1]:g} .. {a[2]:g}|{a[3]:g} .. {a[4]:g}|{a[5]:g} .. {a[6]:g}|" for a in L["areas"]]
    t.append("\n## Marks (lower side = ground, looks along -Z of the part)\n|name|x, y, z|looks to x, z|for|\n|---|---|---|---|")
    t += [f"|{m[0]}|{n(*m[1:4])}|{n(*m[4:6])}|{m[7]}{' · SEAT' if m[6].get('Seat') else ''}|" for m in L["marks"] if not m[0].endswith("To")]
    t.append("\n## Uses\n|id|x, y, z|words|note|\n|---|---|---|---|")
    t += [f"|{u[0]}|{n(*u[1])}|{', '.join(f'{k} {v}' for k, v in u[2].items())}|{u[3]}|" for u in L["uses"]]
    t.append("\n## Paths\n|name|points|\n|---|---|")
    t += [f"|{p[0]}|{' > '.join(n(*q) for q in p[2])} ({p[1]})|" for p in L["paths"]]
    t.append("\n## Lamps (Lights.Lamp_<id>, zone = word of `power`)\n|id|x, y, z|kind|zone|range|flicker|\n|---|---|---|---|---|---|")
    t += [f"|{l['id']}|{n(*l['pos'])}|{l['kind']}|{l['zone']}|{l['range']}|{l['flicker']}|" for l in L["lamps"]]
    t.append(f"\nW1 to W3 are the moon in the windows, never switch them. {len(L['flames'])} candles burn: places in Look.candles, for `Flames.candles`; until then small glowing flames of the map.")
    t.append("\nMoving things: DoorL DoorR (churchDoor), Coin1 Coin2 Coin3, Folder, Van. Rooms for the sound: church, awning (porch). Noise: drip in the bucket, spot_mains at K1, spot_gutter at the porch.")
    t.append("\n## Test\n" + (folder / "TESTED.txt").read_text() if (folder / "TESTED.txt").exists() else "")
    (folder / "README.md").write_text("\n".join(t).rstrip() + "\n")
