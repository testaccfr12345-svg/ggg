"""writes README.md out of the layout. The words stand here, the numbers come from make.py"""
from pathlib import Path

HEAD = """# Map_Church (M4, beat 4.9 `church`, scene 3 ELENA)
Made by `python3 maps/Map_Church/make.py` (writes layout.json, src/shared/Look/Map_Church.lua, top.png, this file). Build step: `build/55_map_church.lua`. Change numbers only in make.py, words of this page in readme.py.

![plan](top.png)

-z = altar, +x = right hand of the player who comes in. Floor of the church y 0, raised part y 1, porch -0.6, forecourt -2.4, road -3. Inside 40 wide, 80 long, 41 high under the ridge.

Names out of story/script_m4.json: `CHURCH`, `Row3`, `SideDoor`.
**The place.** A parish with one aisle: there was money for the arches on the right only, on the left flat pillars answer them. The big door has been shut for years, people use the small one at the side. Everything here costs a coin or was brought by somebody: the lamp on a coin box, the shelf with food people leave for people, the bucket under the leak. No figures, no crosses.
**The way.** Gate, small lit door and side aisle lie in one line: he sees the porch lamp from the first second. Inside the aisle leads to the coin lamp half way on the right and to the three rows of candles at its end, the moonlit nave stands behind the arches on his left.
**The scene.** Row4, Row3End, CoinBox have a free line to her face: no column, no bench. From Row6 he sees her head and shoulders over the backs of the pews (they are 3.4 high), the pillar with the box and the lamp in one picture. The candles are 36 studs away from her: when the lamp goes out the room stays readable, her face does not.

## How the mission drives it
| what | how |
|---|---|
| start | `map Map_Church, CHURCH` (he stands in the forecourt in the rain, the van behind him in the gate) |
| side door | flag `sideDoor`: open at `enter:PORCH`, shut again at `enter:AISLE` (it swings in to the wall and is solid while shut), open for Rosa at the end. Sounds door_open, door_shut |
| clack, dark | `power coin, off` (flag `dark_coin`), `power coin, on` = light. Lamps K1, K2 and the glowing glass go, a dark bulb stays |
| coins | they lie between her and the end of the pew, he sees them from the aisle. Flags `coin1`, `coin3` = this one is gone · `coinStraight` = the middle one is pushed into the line (0.5 s) |
| SEND COIN TAKE | choices of the scene. The uses `coin` and `folder` are there too if you want them as buttons of the place |
| folder, her phone | flags `folderTaken`, `phoneTaken`: not on the bench any more (she has it in her hands) |
| Elena | seat `Row3` (her back to him) · `Row3Side` = the same seat turned 45 degrees to the aisle (chest and legs together), her head does the rest to the lamp or to him · to the box: `ElenaStep` > `ElenaAtBox`, about four steps · at the end `ElenaStand`, out by `ElenaOut` |
| you | `Enter` > `Row6` > `Row4` > `Row3End` > `CoinBox` > `Folder` |
| Rosa | `SideDoor`: she stands on the porch (y -0.6), one foot goes on the step stone (top y 0, z 1.3 to 2.7) |
| van | model `Van` in Moving stands behind the gate from the start. Path vanArrive, vanLeave. Closed: nobody climbs in here |
| look led | marks `CamXTo` are the points of the 7 camera notes: CamRow6To (her back), CamBoxTo, CamWindowTo (tall window, for both dark parts), CamRow3To (her face), CamCoinsTo, CamSlotTo, CamDoorTo (Rosa) |
| rain | outside Graphics.rain; inside only the water on the panes and its shadows on the floor (beams of the map, they move by themselves) |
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
    t.append("\nMoving things: SideDoor (sideDoor), Coin1 Coin2 Coin3, Folder, ElenaPhone, Van. Rooms for the sound: church, awning (porch). Noise: drip in the bucket, spot_mains at K1, spot_gutter at the porch.")
    t.append("\n## Test\n" + (folder / "TESTED.txt").read_text() if (folder / "TESTED.txt").exists() else "")
    (folder / "README.md").write_text("\n".join(t).rstrip() + "\n")
