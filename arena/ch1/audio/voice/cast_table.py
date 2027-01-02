"""The casting of Chapter 1 (people and voices as in story/STORY_FINAL.md).

base = the voice it starts from: a voice shipped with ZONOS3-Mini (Wyatt, Rupert ...) or a voice designed with VoxCPM2 from a written
description (HERO_0_4 = take 4 of the description of HERO in vs/design.py). Two names = a mix of both. Nobody real was copied.
raw = who he is: age, throat, accent (these move the voice print). rate = his normal speed, 0 slow to 29 fast.
throat 0.93 = a 7 % bigger person: his sound runs 7 % slower and lower, like a tape (after the engine). mood_scale = how strongly he shows what he feels.
f0 = the pitch he should have when he talks calmly, Hz: takes far away from it are thrown away."""
PEOPLE = {
 # ---- the story
 "YOU": dict(f0=(105, 130), role="the little brother, 27", voice="low, slow, dry, slightly hoarse, neutral American",
             base=[("HERO_0_4", 1)], raw={"texture.husky": 1.4}, rate=6, mood_scale=0.8),
 "MARCO": dict(f0=(95, 120), role="the older brother, 34", voice="medium low, slow, soft, warm, a trace of Spanish",
               base=[("MARCO_0_4", 1)], raw={"identity.age": 0.4, "accents_l1.spa": 0.25, "texture.soft": 0.6}, rate=6, eq=dict(warm=1.0)),
 "VARGO": dict(f0=(80, 105), role="the boss, 55", voice="deep, very slow, quiet, light Spanish accent, tired, polite",
               base=[("VARGO_0_2", 1)], raw={"identity.age": 0.8, "accents_l1.spa": 0.5, "texture.soft": 1.0, "texture.deep": 1.2, "pitch.pitch": -0.6},
               rate=4, mood_scale=0.75, throat=0.97, eq=dict(warm=1.5)),
 "ELENA": dict(f0=(150, 190), role="UNKNOWN, 38", voice="low female, slow, a thin edge, slight Spanish accent",
               base=[("ELENA_0_3", 1)], raw={"accents_l1.spa": 0.35, "pitch.pitch": -0.5}, rate=6, mood_scale=0.9),
 "ROSA": dict(f0=(130, 175), role="the driver, 45", voice="female alto, fast, flat, rough",
              base=[("Ximena", 3), ("Savannah", 2)], raw={"texture.husky": 1.4, "identity.age": 1.0, "pitch.pitch": -0.8}, rate=14, mood_scale=0.9),
 "SAL": dict(f0=(115, 150), role="owner of the diner, 64", voice="old, a little high, rough, slow, American city",
             base=[("Wyatt", 1)], raw={"identity.age": 2.0, "texture.raspy": 2.8, "pitch.pitch": 0.8}, rate=7),
 "CONTA": dict(f0=(120, 165), role="keeps the books of the guns, 60", voice="thin tenor, dry throat, Spanish accent",
               base=[("Rodrigo", 3), ("Cillian", 2)], raw={"identity.age": 1.2, "texture.shrill": 0.5, "accents_l1.spa": 0.2}, rate=11, mood_scale=0.85),
 "NEPHEW": dict(f0=(130, 170), role="the guard with one earphone, 22", voice="young, light, bored, Spanish accent",
                base=[("Jett", 1)], raw={"identity.age": -0.5, "pitch.pitch": -0.5, "accents_l1.spa": 0.4, "pitch.pitch_range": -1.0}, rate=10, mood="bored"),
 "GOYO": dict(f0=(90, 115), role="night worker at the docks, 50", voice="deep, soft hum, friendly",
              base=[("Gaspard", 1)], raw={"identity.age": 0.8, "texture.deep": 1.6, "accents_l1.spa": 0.2}, rate=8, throat=0.97),
 "SPY": dict(f0=(125, 165), role="the red cap, 40", voice="medium, soft, exact, out of breath, neutral",
             base=[("Cillian", 1)], raw={"pitch.pitch": 0.4, "accents_en.american": 0.8, "texture.soft": 0.8}, rate=13),
 "BIGMAN": dict(f0=(65, 85), role="the hand from the film, 45", voice="as deep as a man gets, slow",
                base=[("VARGO_0_3", 1)], raw={"texture.deep": 3.0, "pitch.pitch": -0.8}, rate=7, throat=0.93),
 "FRIDAY": dict(f0=(80, 100), role="only a voice on the phone", voice="old, warm, clear, friendly, in no hurry, no accent",
                base=[("Thaddeus", 1)], raw={"identity.age": 1.8, "texture.deep": 0.8, "room.clean": 1.0}, rate=6, fx="phone", mood="friendly slow"),
 "COUNTER_M": dict(f0=(90, 120), role="counts the money, 60", voice="old, quiet, worn",
                   base=[("VARGO_0_1", 1)], raw={"identity.age": 1.8, "texture.soft": 1.5, "accents_l1.spa": 0.2}, rate=7),
 "COUNTER_F": dict(f0=(145, 185), role="counts the money, 50", voice="older woman, quiet, looks down",
                   base=[("Ginevra", 1)], raw={"identity.age": 1.2, "texture.soft": 1.0, "pitch.pitch": -0.5}, rate=7),
 # ---- Vargo's street men (Mission 1)
 "BETO": dict(f0=(105, 140), role="the man under the lamp", voice="easy chest voice, Latin accent",
              base=[("Thiago", 1)], raw={"accents_l1.spa": 0.15}, rate=10),
 "LOADER": dict(f0=(100, 140), role="loads the truck", voice="rough, fed up",
                base=[("HERO_0_3", 1)], raw={"texture.raspy": 0.4, "texture.deep": 0.5, "accents_l1.spa": 0.2}, rate=10, mood_scale=0.75),
 "NUEVO": dict(f0=(140, 175), role="the new one, 21", voice="young, breaking, fast",
               base=[("HERO_0_2", 1)], raw={"identity.age": -0.7, "accents_l1.spa": 0.2}, rate=13, mood_scale=0.75),
 "TITO": dict(f0=(100, 135), role="has the key", voice="dark, hard, impatient",
              base=[("Lorenzo", 1)], raw={"texture.raspy": 0.8, "texture.deep": 1.0, "pitch.pitch": -0.5, "accents_l1.spa": 0.2}, rate=11, mood_scale=0.9),
 "FLACO": dict(f0=(145, 185), role="the thin one", voice="thin, high, quick",
               base=[("HERO_0_1", 1)], raw={"accents_l1.spa": 0.6, "texture.shrill": 1.2}, rate=14, throat=1.03),
 "RAFA": dict(f0=(115, 150), role="the third man in the yard", voice="hoarse, flat",
              base=[("VARGO_0_4", 1)], raw={"texture.raspy": 2.6, "accents_l1.spa": 0.5}, rate=11),
 "MEMO": dict(f0=(80, 105), role="waits in front", voice="deep, slow, worried",
              base=[("Wyatt", 1), ("Lorenzo", 1)], raw={"texture.deep": 2.0, "accents_l1.spa": 0.4}, rate=6),
 # ---- the guards (V1 to V8)
 "V1": dict(f0=(90, 135), role="guard, pistol (V1)", voice="plain, a little nasal",
                  base=[("Minjun", 3), ("Cillian", 2)], raw={"texture.shrill": 0.5, "accents_l1.spa": 0.3}, rate=11),
 "V2": dict(f0=(130, 165), role="guard, pistol (V2)", voice="light, clipped",
                  base=[("Arjun", 1)], raw={"accents_l1.spa": 0.5}, rate=12),
 "V3": dict(f0=(95, 120), role="guard, pistol (V3)", voice="dark, flat, slow to react",
                  base=[("Gaspard", 1), ("Thiago", 1)], raw={"texture.raspy": 1.5}, rate=10),
 "V4": dict(f0=(100, 135), role="guard, rifle (V4)", voice="hard, clear, foreign",
                   base=[("Wolfgang", 1)], raw={"texture.authoritative": 1.5}, rate=12),
 "V5": dict(f0=(105, 140), role="guard, rifle (V5)", voice="hoarse, the oldest of them",
                   base=[("MARCO_0_2", 1)], raw={"texture.raspy": 2.0, "identity.age": 0.6}, rate=11),
 "V6": dict(f0=(115, 160), role="guard, rifle (V6)", voice="bright, quick, strong accent",
                   base=[("Chaitanya", 1)], raw={"accents_l1.spa": 0.5}, rate=13),
 "V7": dict(f0=(62, 85), role="the huge one, shotgun (V7)", voice="very deep, growling",
               base=[("Wyatt", 1)], raw={"texture.deep": 4.0, "pitch.pitch": -1.5, "texture.raspy": 0.8}, rate=9, throat=0.93),
 "V8": dict(f0=(85, 110), role="Vargo's bodyguard (V8)", voice="cold, exact, British: the hired outsider",
                   base=[("Rupert", 1)], raw={"texture.authoritative": 2.0, "pitch.pitch_range": -1.0}, rate=8, mood="cold"),
 # ---- extra
 "DEALER": dict(f0=(125, 170), role="sells the guns", voice="high for a man, greasy, talks too much",
                base=[("Lorenzo", 1), ("Jett", 1)], raw={"pitch.pitch_range": 1.0, "texture.shrill": 1.0}, rate=16),
 "CIVILIAN_M": dict(f0=(140, 180), role="man on the square", voice="ordinary, light",
                    base=[("Haoran", 1)], raw={"accents_en.american": 0.8}, rate=11),
 "CIVILIAN_F": dict(f0=(200, 250), role="woman on the square", voice="ordinary, bright",
                    base=[("Leonor", 1)], raw={"accents_en.american": 0.6}, rate=11),
 "RADIO": dict(f0=(190, 235), role="reads the news on Rosa's radio", voice="neutral, clear, American, a morning voice",
               base=[("Savannah", 1)], raw={}, rate=14, mood="plain"),
}
ALIAS = {"HERO": "YOU", "BROTHER": "YOU", "UNKNOWN": "ELENA", "KINGPIN": "FRIDAY", "VOICE": "FRIDAY", "RED_CAP": "SPY", "MAN": "BETO", "PHONE": "MEMO",
         "ROOKIE": "NUEVO", "GUN_DEALER": "DEALER", "CIVILIAN": "CIVILIAN_M", "GUARD": "NEPHEW", "GUNMAN_A": "V1", "GUNMAN_B": "V2", "GUNMAN_C": "V3",
         "SOLDIER_A": "V4", "SOLDIER_B": "V5", "SOLDIER_C": "V6", "HEAVY": "V7", "BODYGUARD": "V8", "GUARD_A": "V1", "GUARD_B": "V2", "GUARD_C": "V3"}

# Who of the numbered men has which guard voice (goes into VoiceData.men, so he talks and shouts with the same one).
# Men who stand together never share a voice. M6 is as the writers gave it.
MEN = {
 "M2": "V1 V3 V6 V4 V5 V2 V8 V4 V5 V6 V3 V2 V1 V8 V4 V7",
 "M3": "V5 V2 V4 V6 V3 V1 V8",
 "M4": "V2 V5 V3 V1 V6 V4 V8 V4 V3 V6 V7",
 "M5": "V1 V4 V5 V2 V3 V6 V2 V4 V1 V7 V8 V5 V3",
 "M6": "V4 V5 V6 V2 V3 V1 V5 V6 V2 V7 V4 V2 V1 V3 V8 V8",
}
