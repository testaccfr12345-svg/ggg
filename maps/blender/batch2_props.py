from kit import *

DARK = (0.06, 0.06, 0.065)
GREEN = (0.16, 0.22, 0.12)
clear_all()


def van():
    join("Body", [box("Body", (18, 7.2, 1.3), (0, 0, 1.9), 0.1), box("Body", (12.4, 7.6, 7.8), (-2.6, 0, 6.2), 0.12),
                  box("Body", (5.2, 7.2, 3.0), (6.4, 0, 4.0), 0.25), box("Body", (3.6, 6.8, 0.2), (6.1, 0, 7.4))])
    join("Glass", [tapered("Glass", 4.6, 6.9, 3.4, 6.7, 1.9, (6.3, 0, 5.5))])
    join("Wheel", [cyl("Wheel", 1.45, 1.0, (x, y, 1.45), (R(90), 0, 0), 12) for x in (-6, 5.6) for y in (-3.2, 3.2)])
    join("Light", [box("Light", (0.1, 1.3, 0.6), (9.0, y, 3.2)) for y in (-2.6, 2.6)])
    join("Tail", [box("Tail", (0.1, 0.6, 1.4), (-8.82, y, 3.4)) for y in (-3.3, 3.3)])
    join("Chrome", [box("Chrome", (0.4, 7.4, 0.6), (x, 0, 1.2)) for x in (-9.0, 9.1)])
    finish("Van", {"Body": (0.8, 0.8, 0.78), "Glass": (0.03, 0.04, 0.05), "Wheel": DARK, "Light": (1, 1, 0.9), "Tail": (0.7, 0.05, 0.05), "Chrome": (0.4, 0.4, 0.4)})


def tire_stack():
    join("Tire", [ring("Tire", 1.25, 0.48, (0.1 * i, 0.08 * i, 0.48 + i * 0.92), (0, 0, 0)) for i in range(3)])
    finish("TireStack", {"Tire": (0.05, 0.05, 0.05)})


def cooler():
    join("Body", [box("Body", (2.4, 1.5, 1.4), (0, 0, 0.7), 0.06)])
    join("Lid", [box("Lid", (2.5, 1.6, 0.3), (0, 0, 1.5), 0.06), box("Lid", (1.2, 0.2, 0.15), (0, 0, 1.72))])
    finish("Cooler", {"Body": (0.2, 0.35, 0.6), "Lid": (0.85, 0.85, 0.85)})


def boombox():
    join("Body", [box("Body", (2.2, 0.7, 1.2), (0, 0, 0.6), 0.05), box("Body", (0.12, 0.12, 0.5), (-0.9, 0, 1.4)), box("Body", (0.12, 0.12, 0.5), (0.9, 0, 1.4)), box("Body", (1.9, 0.12, 0.12), (0, 0, 1.65))])
    join("Speaker", [cyl("Speaker", 0.38, 0.1, (x, -0.36, 0.55), (R(90), 0, 0), 12) for x in (-0.62, 0.62)])
    finish("Boombox", {"Body": (0.15, 0.15, 0.16), "Speaker": (0.04, 0.04, 0.04)})


def bottles():
    import random
    random.seed(4)
    objs = []
    for i in range(6):
        x, y = random.uniform(-0.8, 0.8), random.uniform(-0.8, 0.8)
        if i < 4:
            objs.append(cyl("Glass", 0.16, 0.85, (x, y, 0.425), verts=8))
            objs.append(cyl("Glass", 0.06, 0.32, (x, y, 1.0), verts=6))
        else:
            o = cyl("Glass", 0.16, 0.85, (x, y, 0.16), (R(90), 0, random.uniform(0, 3)), 8)
            objs.append(o)
    join("Glass", objs)
    finish("Bottles", {"Glass": (0.15, 0.3, 0.12)})


def pallet_rack():
    fr = []
    for x in (-8, 8):
        for y in (-2, 2):
            fr.append(box("Frame", (0.4, 0.4, 14), (x, y, 7)))
        for z in (1.5, 5.5, 9.5, 13):
            fr.append(box("Frame", (0.15, 4, 0.15), (x, 0, z)))
        for z0 in (1.5, 5.5, 9.5):
            fr.append(box("Frame", (0.12, math.hypot(4, 4), 0.12), (x, 0, z0 + 2), 0, (R(45), 0, 0)))
    bm = []
    for z in (0.5, 4.8, 9.2):
        for y in (-2, 2):
            bm.append(box("Beam", (16, 0.3, 0.6), (0, y, z)))
    deck = [box("Deck", (16, 4, 0.08), (0, 0, z + 0.33)) for z in (4.8, 9.2)]
    join("Frame", fr)
    join("Beam", bm)
    join("Deck", deck)
    finish("PalletRack", {"Frame": (0.1, 0.2, 0.45), "Beam": (0.85, 0.4, 0.05), "Deck": (0.3, 0.3, 0.3)})


def forklift():
    join("Body", [box("Body", (5.2, 3.6, 1.6), (0, 0, 1.6), 0.12), box("Body", (1.6, 3.6, 2.4), (-2.2, 0, 3.4), 0.2), box("Body", (2.2, 3.0, 0.8), (0.4, 0, 2.8), 0.05)])
    guard = [box("Guard", (0.15, 0.15, 4.0), (x, y, 4.4)) for x in (-1.4, 1.6) for y in (-1.6, 1.6)]
    guard += [box("Guard", (3.2, 0.15, 0.15), (0.1, y, 6.35)) for y in (-1.6, 1.6)] + [box("Guard", (0.12, 3.3, 0.12), (x, 0, 6.35)) for x in (-1.3, -0.4, 0.5, 1.4)]
    guard += [box("Guard", (0.2, 0.25, 7.5), (3.0, y, 3.9)) for y in (-1.1, 1.1)] + [box("Guard", (0.2, 2.6, 0.25), (3.0, 0, z)) for z in (1.2, 4.0, 7.5)]
    join("Guard", guard)
    join("Fork", [box("Fork", (3.6, 0.35, 0.15), (4.9, y, 0.45)) for y in (-0.9, 0.9)] + [box("Fork", (0.15, 0.35, 2.2), (3.2, y, 1.5)) for y in (-0.9, 0.9)] + [box("Fork", (0.2, 2.6, 1.4), (3.25, 0, 1.4))])
    join("Seat", [box("Seat", (1.2, 1.4, 0.4), (-0.6, 0, 3.4)), box("Seat", (0.3, 1.4, 1.2), (-1.2, 0, 4.1))])
    join("Wheel", [cyl("Wheel", 0.75, 0.6, (x, y, 0.75), (R(90), 0, 0), 10) for x in (-1.6, 1.9) for y in (-1.6, 1.6)])
    finish("Forklift", {"Body": (0.85, 0.6, 0.05), "Guard": DARK, "Fork": (0.1, 0.1, 0.1), "Seat": (0.05, 0.05, 0.05), "Wheel": (0.03, 0.03, 0.03)})


def container():
    L, Wd, H = 20, 8, 8.6
    body = [box("Body", (L, Wd, H), (0, 0, H / 2))]
    for i in range(19):
        x = -L / 2 + 1 + i * 1.0
        for y in (-Wd / 2 - 0.08, Wd / 2 + 0.08):
            body.append(box("Body", (0.5, 0.16, H - 0.8), (x, y, H / 2)))
    for y in (-2, 2):
        body.append(box("Body", (0.12, 3.8, H - 0.8), (L / 2 + 0.06, y, H / 2)))
    join("Body", body)
    fr = [box("Frame", (0.4, 0.4, H + 0.1), (x, y, H / 2)) for x in (-L / 2, L / 2) for y in (-Wd / 2, Wd / 2)]
    fr += [box("Frame", (L, 0.35, 0.35), (0, y, z)) for y in (-Wd / 2, Wd / 2) for z in (0.17, H - 0.1)]
    fr += [box("Frame", (0.35, Wd, 0.35), (x, 0, z)) for x in (-L / 2, L / 2) for z in (0.17, H - 0.1)]
    fr += [box("Frame", (0.12, 0.12, H - 1), (L / 2 + 0.2, y, H / 2)) for y in (-3, -1, 1, 3)]
    join("Frame", fr)
    finish("Container", {"Body": (0.5, 0.15, 0.1), "Frame": (0.35, 0.1, 0.08)})


def catwalk():
    L = 16
    join("Grate", [box("Grate", (L, 3.6, 0.15), (0, 1.8, 0))] + [box("Grate", (L, 0.08, 0.35), (0, 3.6, 0.15))])
    rail = [box("Rail", (L, 0.12, 0.12), (0, 3.55, z)) for z in (1.9, 3.6)]
    rail += [box("Rail", (0.12, 0.12, 3.6), (x, 3.55, 1.8)) for x in range(-8, 9, 2)]
    rail += [box("Rail", (0.15, 0.15, math.hypot(3.2, 3)), (x, 1.6, -1.5), 0, (R(-47), 0, 0)) for x in (-6, 0, 6)]
    join("Rail", rail)
    finish("Catwalk", {"Grate": (0.2, 0.2, 0.21), "Rail": (0.12, 0.12, 0.13)})


def stairs():
    run, rise, w = 14, 12, 3.6
    ang = math.atan2(rise, run); ln = math.hypot(run, rise)
    rails = [box("Rail", (ln, 0.15, 0.5), (run / 2, y, rise / 2), 0, (0, -ang, 0)) for y in (-w / 2, w / 2)]
    rails += [box("Rail", (ln, 0.1, 0.1), (run / 2, y, rise / 2 + 3.2), 0, (0, -ang, 0)) for y in (-w / 2, w / 2)]
    rails += [box("Rail", (0.1, 0.1, 3.2), (run * t, y, rise * t + 1.6)) for t in (0.05, 0.5, 0.95) for y in (-w / 2, w / 2)]
    join("Rail", rails)
    n = 16
    join("Grate", [box("Grate", (0.9, w, 0.12), (run * (i + 0.5) / n, 0, rise * (i + 1) / n)) for i in range(n)])
    finish("Stairs", {"Rail": (0.12, 0.12, 0.13), "Grate": (0.2, 0.2, 0.21)})


def hanging_lamp():
    join("Pole", [cyl("Pole", 0.05, 6, (0, 0, -3), verts=4)])
    join("Head", [tapered("Head", 0.6, 0.6, 2.6, 2.6, 1.1, (0, 0, -7.1))])
    bpy.context.view_layer.objects.active = bpy.data.objects["Head"]
    o = bpy.data.objects["Head"]
    o.rotation_euler = (R(180), 0, 0); o.location = (0, 0, -6.0)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    join("Bulb", [cyl("Bulb", 0.5, 0.1, (0, 0, -7.0), verts=10)])
    finish("HangingLamp", {"Pole": DARK, "Head": (0.25, 0.3, 0.25), "Bulb": (1, 0.9, 0.7)})


def desk():
    join("Wood", [box("Wood", (6, 3, 0.2), (0, 0, 3.1))])
    join("Metal", [box("Metal", (0.15, 2.8, 3.0), (-2.85, 0, 1.5)), box("Metal", (1.8, 2.8, 3.0), (2.0, 0, 1.5)), box("Metal", (4, 0.1, 1.6), (-0.5, 1.35, 2.2))] + [box("Metal", (1.6, 0.05, 0.08), (2.0, -1.42, z)) for z in (0.9, 1.9, 2.7)])
    finish("Desk", {"Wood": (0.4, 0.28, 0.18), "Metal": (0.3, 0.32, 0.33)})


def office_chair():
    p = [box("Plastic", (1.8, 1.8, 0.35), (0, 0, 2.0), 0.08), box("Plastic", (1.7, 0.3, 2.0), (0, 0.85, 3.3), 0.08), cyl("Plastic", 0.12, 1.6, (0, 0, 1.0), verts=6)]
    for a in range(5):
        t = a * 2 * math.pi / 5
        p.append(box("Plastic", (1.1, 0.2, 0.15), (0.55 * math.cos(t), 0.55 * math.sin(t), 0.25), 0, (0, 0, t)))
    join("Plastic", p)
    finish("OfficeChair", {"Plastic": (0.05, 0.05, 0.06)})


def filing_cabinet():
    join("Metal", [box("Metal", (1.6, 2.2, 4.6), (0, 0, 2.3), 0.03)] + [box("Metal", (1.4, 0.05, 0.06), (0, -1.12, z)) for z in (1.15, 2.3, 3.45)] + [box("Metal", (0.5, 0.12, 0.1), (0, -1.15, z)) for z in (0.8, 1.95, 3.1, 4.2)])
    finish("FilingCabinet", {"Metal": (0.35, 0.37, 0.36)})


def workbench():
    join("Wood", [box("Wood", (8, 3, 0.35), (0, 0, 3.3)), box("Wood", (7.6, 2.6, 0.15), (0, 0, 0.9))])
    join("Metal", [box("Metal", (0.3, 0.3, 3.2), (x, y, 1.6)) for x in (-3.7, 3.7) for y in (-1.3, 1.3)] + [box("Metal", (0.8, 0.6, 0.6), (3.0, -1.0, 3.75)), box("Metal", (0.3, 0.3, 0.3), (3.0, -1.5, 3.75))])
    finish("Workbench", {"Wood": (0.45, 0.33, 0.2), "Metal": (0.15, 0.25, 0.4)})


def gun_crate():
    join("Body", [box("Body", (5, 1.7, 1.3), (0, 0, 0.65), 0.04), box("Body", (5.1, 1.8, 0.2), (0, 0, 1.35))] + [box("Body", (0.15, 1.75, 1.32), (x, 0, 0.66)) for x in (-2, 2)])
    join("Metal", [box("Metal", (0.3, 0.1, 0.3), (x, -0.9, 0.9)) for x in (-1.2, 1.2)] + [box("Metal", (0.5, 0.3, 0.15), (x, 0, 1.12)) for x in (-2.4, 2.4)])
    finish("GunCrate", {"Body": GREEN, "Metal": (0.2, 0.2, 0.2)})


def ammo_crate():
    join("Body", [box("Body", (2.0, 1.2, 1.1), (0, 0, 0.55), 0.04), box("Body", (2.05, 1.25, 0.18), (0, 0, 1.15))])
    join("Metal", [box("Metal", (0.3, 0.1, 0.25), (0, -0.62, 0.85)), box("Metal", (0.8, 0.12, 0.1), (0, 0, 1.3))])
    finish("AmmoCrate", {"Body": GREEN, "Metal": (0.2, 0.2, 0.2)})


def generator():
    join("Frame", [box("Frame", (0.25, 0.25, 3), (x, y, 1.5)) for x in (-2, 2) for y in (-1.3, 1.3)] + [box("Frame", (4.2, 0.25, 0.25), (0, y, z)) for y in (-1.3, 1.3) for z in (0.12, 2.9)])
    join("Body", [box("Body", (2.4, 2.0, 1.7), (-0.6, 0, 1.2), 0.1), box("Body", (1.5, 2.2, 1.0), (1.2, 0, 2.3), 0.15), cyl("Body", 0.45, 1.4, (1.3, 0, 1.0), (R(90), 0, 0), 10)])
    finish("Generator", {"Frame": DARK, "Body": (0.85, 0.65, 0.05)})


def locker():
    join("Metal", [box("Metal", (3.2, 1.6, 6.5), (0, 0, 3.25), 0.03)] + [box("Metal", (0.04, 0.04, 6.2), (0, -0.82, 3.25))] + [box("Metal", (1.0, 0.04, 0.05), (x, -0.82, z)) for x in (-0.8, 0.8) for z in (5.4, 5.6, 5.8, 1.0, 1.2)])
    finish("Locker", {"Metal": (0.25, 0.32, 0.4)})


def tarp():
    join("Tarp", [lump("Tarp", 3.0, (0, 0, 1.2), 21, 2, 0.6), lump("Tarp", 2.4, (2.4, 0.6, 1.0), 33, 2, 0.6)])
    finish("Tarp", {"Tarp": (0.12, 0.22, 0.4)})


def gun_rack():
    join("Board", [box("Board", (7, 0.3, 3.4), (0, 0.15, 0)), box("Board", (7, 0.6, 0.2), (0, 0.45, -1.2))])
    guns = []
    for i in range(4):
        x = -2.6 + i * 1.75
        guns += [box("Gun", (0.18, 0.15, 1.0), (x, 0.45, 1.05)), box("Gun", (0.3, 0.18, 1.3), (x, 0.45, -0.1)), box("Gun", (0.35, 0.16, 0.9), (x, 0.45, -1.0), 0, (0, R(10), 0)), box("Gun", (0.16, 0.14, 0.6), (x + 0.25, 0.45, 0.05), 0, (0, R(20), 0))]
    join("Gun", guns)
    finish("GunRack", {"Board": (0.35, 0.25, 0.15), "Gun": (0.06, 0.06, 0.06)}, view=(0.4, 1.4, 0.3))


_ONLY = __import__('os').environ.get('ONLY')
for f in (van, tire_stack, cooler, boombox, bottles, pallet_rack, forklift, container, catwalk, stairs, hanging_lamp, desk, office_chair, filing_cabinet, workbench, gun_crate, ammo_crate, generator, locker, tarp, gun_rack):
    if not _ONLY or f.__name__ in _ONLY.split(','):
        f()
