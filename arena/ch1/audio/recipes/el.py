"""Sounds made with ElevenLabs (sound effects v3), ordered by the owner on 30 Dec 2026: what was silent until then, and what was a borrowed piece of something else.
The names begin with el_: Mix takes el_NAME wherever the game asks for NAME, so the old files stay as they are and need no new upload. The recordings lie beside the others as el_<first words of the prompt>__<n>.mp3 (tools: scratch el/get.py).
Every take is cut by itself: from a little before the first sound to where it has died away, its loudest moment is the hit."""
import re
import numpy as np
import fetch, kit
from kit import E, L, SR, rec, shot

A, B, C = "HitNewA", "HitNewB", "HitNewC"
soft = E(("hp", 90), ("high", 11000, -2))


def takes(words, longest, first, tail, fx):
    out = []
    for f in sorted(fetch.RAW.glob(f"el_{words}*.mp3")):
        i = f.stem
        x = rec(i)
        w = int(0.01 * SR)
        e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, "same"))
        e = 20 * np.log10(e + 1e-7)
        top = float(e.max())
        on = np.where(e > top - tail)[0]
        hit = int(e.argmax())
        if first:  # the first thing that happens is the hit: a click, a beep, a landing
            hit = int(np.where(e > top - 9)[0][0]) + int(0.004 * SR)
        a = max(0, on[0] - int(0.012 * SR)) / SR
        # it ends where it is quiet for a quarter of a second, or where it is long enough
        rest = on[on > hit]
        gaps = np.where(np.diff(rest) > 0.28 * SR)[0]
        end = (rest[gaps[0]] if len(gaps) else (rest[-1] if len(rest) else hit)) / SR + 0.06
        a = max(a, hit / SR - (0.03 if first else min(0.35, longest * 0.4) if longest < 2.2 else 2.6))
        b = min(end, a + longest, len(x) / SR)
        out.append([L(i, a, b, max(hit / SR, a + 0.004), fx, fo=min(0.12, (b - a) / 3), fi=0.004)])
    return out


def new(name, words, what, want, near=6, far=35, longest=1.2, file=A, first=True, tail=30, fx=soft, wobble=0.04):
    t = takes(words, longest, first, tail, fx)
    if not t:
        return
    contact = 0.02 if first else min(max(l[0]["hit"] - l[0]["a"] for l in t), longest - 0.05)
    shot("el_" + name, file, what + " (ElevenLabs)", t, contact=contact, want=want, near=near, far=far, longest=longest + 0.05, crest=18, wobble=wobble)


# ---- on the screen
new("ui_ring", "leather_gun_belt", "the ring of the weapons comes: a belt of leather", -33, 0, 0, 0.7, first=False, wobble=.02)
new("ui_tick", "one_tiny_crisp", "a weapon of the ring is under the finger: a small tick", -36, 0, 0, 0.16, wobble=.03)
new("ui_goal", "pencil_writes", "a new thing to do is written down", -33, 0, 0, 0.9, first=False)
new("pencil_line", "pencil_crosses", "a thing to do is crossed out", -31, 0, 0, 0.7, first=False)
new("ui_saved", "small_leather_notebook", "saved: a small book is shut", -34, 0, 0, 0.3)
new("ui_brush", "one_quick_dry", "a stroke of a dry brush", -35, 0, 0, 0.7, first=False)
new("phone_sent", "one_soft_short", "a message goes off", -31, 4, 16, 0.3)
new("heart", "muffled_deep", "his heart when he is nearly down: one double beat", -27, 0, 0, 1.1, fx=E(("lp", 900)), wobble=0)
# ---- his own hands and feet
new("take_thing", "hand_grabs_a_small", "a small thing is taken from the ground", -26, 5, 25, 0.8, first=False)
new("take_keys", "hand_picks_up_a_bunch", "a bunch of keys is taken from the ground", -23, 6, 30, 0.7)
new("take_gun", "hand_picks_up_a_heavy", "a pistol is taken from the ground", -22, 6, 30, 0.7)
new("take_bag", "heavy_duffel_bag_lifted", "a full bag goes up on the shoulder", -23, 6, 30, 1.2, first=False)
new("bag_drop", "heavy_duffel_bag_dropped", "a full bag falls on the ground", -18, 8, 50, 0.6)
new("land_soft", "two_sneakers", "he lands on both feet", -24, 5, 30, 0.5)
new("land_hard", "two_boots", "he lands from high up", -17, 6, 45, 0.6)
new("crouch", "man_crouches", "he goes down on his knees: cloth", -35, 4, 14, 0.6, first=False)
new("jump_off", "sneakers_push", "he pushes himself off", -29, 5, 22, 0.5)
new("paper_take", "hand_pulls_a_sheet", "a sheet is pulled out of an envelope", -28, 5, 22, 1.0, first=False)
new("envelope_down", "paper_envelope", "an envelope falls on a desk", -26, 6, 30, 0.3)
new("phone_put", "smartphone_laid", "a phone is laid on wood", -25, 6, 30, 0.35)
new("phone_up", "smartphone_pulled", "a phone comes out of a pocket", -31, 4, 16, 0.7, first=False)
new("phone_down", "smartphone_slides", "a phone goes back into a pocket", -32, 4, 16, 0.7, first=False)
new("necklace", "thin_gold_necklace", "a thin chain is torn off", -24, 5, 25, 1.0, first=False, tail=26)
new("necklace_hang", "thin_gold_chain", "a thin chain hangs out of a hand", -33, 4, 18, 1.2, first=False)
# ---- locks, switches, doors (what lands on a frame)
new("door_handle", "steel_door_handle_pressed", "a door handle goes down", -24, 6, 35, 0.4)
new("door_push", "flat_hand", "a hand pushes a heavy door", -23, 7, 40, 0.6)
new("lock_turn", "key_turns", "a key turns in the lock of a door", -23, 6, 35, 1.2, first=False)
new("lock_key", "key_pushed", "a key goes into a padlock", -26, 5, 25, 0.8, first=False)
new("switch_click", "light_switch", "a light switch", -24, 6, 30, 0.2)
new("cord_click", "work_lamp", "the cord of a lamp is pulled", -24, 6, 30, 0.5)
new("shop_cord", "work_lamp", "the cord of the work lamp is pulled", -24, 6, 30, 0.5)
new("switch_big", "big_industrial", "a big switch is thrown", -15, 12, 120, 0.7, B)
new("lever", "big_industrial", "a lever", -18, 9, 80, 0.7, B)
new("lever_heavy", "heavy_rusty", "a heavy lever: it does not want to, then it does", -17, 9, 90, 1.1, B, first=False)
new("charge_set", "heavy_magnetic", "the charge snaps on steel", -18, 8, 60, 0.4)
new("charge_dial", "mechanical_timer", "the dial of the charge", -28, 5, 25, 1.3, first=False)
new("charge_armed", "small_electronic", "the charge is ready: it beeps", -25, 7, 50, 0.9)
new("safe_bolt", "thick_steel_bolts", "the bolts of a safe slide back", -17, 8, 60, 0.9, B, first=False)
new("coin_drop", "one_coin_falls", "a coin falls into a box", -22, 6, 40, 0.6)
new("coin_slide", "one_coin_pushed", "a coin is pushed over wood", -29, 5, 25, 0.8, first=False)
new("radio_tap", "finger_taps", "a finger taps twice on a radio", -25, 5, 30, 1.0)
new("visor_drop", "metal_visor", "a visor falls shut", -21, 7, 45, 0.5)
# ---- things that fall, break, move
new("door_scrape", "heavy_wooden_wardrobe", "something heavy scrapes over stone", -20, 8, 60, 1.3, B, first=False)
new("dust_fall", "small_stones", "small stones and dust come down", -27, 7, 45, 1.5, B, first=False, tail=24)
new("window_open", "old_wooden_sash", "a wooden window is pushed up", -20, 8, 60, 1.2, B, first=False)
new("wood_drop", "one_wooden_plank", "a board falls", -16, 9, 80, 0.5, B)
new("chain_fall", "heavy_iron_chain", "a heavy chain falls", -16, 9, 80, 1.1, B)
new("rope_creak", "thick_rope", "a rope takes a weight", -25, 10, 90, 1.5, B, first=False)
new("cart_stop", "steel_tool_cart", "the tool cart stands", -21, 8, 50, 1.0, B)
new("stool_push", "metal_stool", "a stool falls over", -17, 9, 70, 0.8, B)
new("car_ram", "car_rams", "a car rams the van", -10, 20, 220, 1.0, B)
new("van_hit", "bullet_punches", "a bullet hits the van", -14, 14, 140, 0.45, B)
new("prop_wire", "wire_fence", "a wire fence shakes", -22, 8, 60, 1.1, B, first=False)
new("fence_cut", "bolt_cutters", "a wire of the fence is cut", -18, 8, 60, 0.4)
new("crate_open", "wooden_crate_lid", "the lid of a crate gives", -17, 9, 80, 1.0, B, first=False)
new("locker_open", "steel_locker", "a steel locker opens", -18, 9, 70, 0.9, B)
new("lamp_flicker", "old_fluorescent", "an old lamp comes on", -24, 9, 60, 0.9, B)
new("shell_fall", "empty_brass", "an empty shell falls and rolls", -26, 5, 30, 0.8)
new("bullet_near", "bullet_passes", "a bullet passes close by", -18, 0, 0, 0.35)
new("lock_springs", "padlock", "a padlock springs open", -22, 6, 35, 0.3)
# ---- long ones, read from the disk
new("door_steel", "heavy_steel_fire_door_swings", "a steel door opens", -19, 10, 90, 2.4, C, first=False)
new("door_steel_shut", "heavy_steel_fire_door_falls", "a steel door falls shut", -15, 12, 120, 1.6, C)
new("door_open", "old_wooden_apartment_door_opens", "a wooden door opens", -23, 8, 55, 2.0, C)
new("door_shut", "old_wooden_apartment_door_shuts", "a wooden door shuts", -18, 9, 70, 0.8, C, first=False)
new("shutter_up", "metal_roll_up_shutter_of_a_workshop_pushed", "a roll shutter goes up by hand", -16, 12, 120, 3.9, C, first=False)
new("shutter_down", "metal_roll_up_shutter_of_a_workshop_pulled", "a roll shutter comes down", -16, 12, 120, 3.4, C, first=False)
new("gate_open", "chain_link", "a wire gate swings open", -20, 9, 80, 1.6, C, first=False)
new("dog_growl", "big_guard_dog_growls", "a big dog growls behind a door", -22, 9, 70, 2.0, C)
new("dog_bark", "big_guard_dog_barks", "a big dog barks behind a door", -17, 14, 140, 3.2, C)
new("generator_start", "old_diesel", "a generator starts", -17, 14, 140, 4.0, C)
new("power_out", "power_of_a_big_warehouse_goes", "all the power goes out", -14, 25, 260, 3.4, C)
new("power_on", "power_of_a_big_warehouse_comes", "the power comes back, lamp after lamp", -15, 25, 260, 3.2, C)
