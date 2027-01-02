# Voices of THE HIT

Every person of the chapter has an own voice. The engine is **ZONOS3-Mini** (free, runs here without internet and without an account). The tools and the casting lie in this folder; the heavy part (models, engine, 7 GB) lies outside the repo, normally in `~/voice_studio`.

## All commands

```
cd arena/ch1/audio/voice
./setup.sh                 # once per computer: 3 GB of downloads, then it builds the engine (15 to 30 minutes), then it speaks a test line
python3 say.py --list      # what there is to do
python3 say.py --threads 4 # speaks EVERYTHING: all src/missions/*_Words.lua and the shouts. Run it in the background
python3 check_voices.py    # is everybody one person, and nobody somebody else
python3 pack.py            # packs/V_YOU V_ELENA V_ROSA V_PEOPLE V_GUARDS .ogg + src/shared/VoiceData.lua
python3 listen.py          # hears every line again out of the packed files, names the 20 least good ones
```

- **Words changed?** Run `tools/script2words.py`, then the same four commands. Only lines whose words, mood or voice changed are spoken again, only files that changed get the word `NEW: upload it`.
- The single lines lie in `~/voice_studio/lines` (about 200 MB, never into the repo). `say.py` can be stopped at any time and goes on where it was.
- One line again: `python3 say.py --ids M2_CONTA_01 --redo` (new takes with other seeds; `--takes 6` gives more to choose from, another `mood` or `say` in the script changes the acting). One person again: `--who CONTA --redo`.
- When others work on the same computer: `--threads 2` and `python3 ../../tools/seat.py --mb 2800 -- python3 say.py`.
- For human ears: `python3 listen.py --mp3 ~/voice_studio/mp3` makes one mp3 per person.

## What the tools do

- **say.py** 2 takes of every line. A listener checks the words, the end, holes, clipping, speed, the voice and its pitch, and keeps the take that sounds most like a living person; a bad line gets new takes with a softer mood, up to 4 rounds. For the final version: `--takes 4 --best 6`: also the good lines get four more takes, and the best one stays. Result: 44.1 kHz mono, -18 LUFS, true peak under -1.5 dBTP, 30 ms of quiet at both ends, and `report.json` (duration, heard words, word error, seed, pitch, mouth with 12 digits a second). Moods are free words (`vs/moods.py` knows about 170: calm, threat, tired, warm, held back, scared, out of breath, shout, order, whisper, cold ...). In `say`: `*word*` leans on it, `[pause]` `[short pause]` `[long pause]`.
- **Phone, radio, thoughts and rooms are not in the files**: `Mix.lua` does that in the game. `say.py --chain` puts them in (for a film outside the game).
- **shouts.py** picks the shouts: two words for the groups one hears often, one for the rest, every guard begins at another word.
- **pack.py** one person = one file, 5 files. Too long: the smallest person moves to the file with the most room, then second shouts are left out. It refuses words that must not be uploaded (swearing, killing, shooting, blood, pain, drugs; `vs/danger.py`) until the id stands in `allow.txt`.
- **cast_table.py** the casting to read and change; `python3 build_cast.py` writes `cast.json` and `cast/voice`. `MEN` says which numbered man has which guard voice; it goes into the game as `VoiceData.men`.

## Who has which voice

| Name | Who | Voice | Made from |
|---|---|---|---|
| YOU | the little brother, 27 | low, slow, dry, slightly hoarse, neutral American | HERO_0_4 |
| MARCO | the older brother, 34 | medium low, slow, soft, warm, a trace of Spanish | MARCO_0_4 |
| VARGO | the boss, 55 | deep, very slow, quiet, light Spanish accent, tired, polite | VARGO_0_2 |
| ELENA | UNKNOWN, 38 | low female, slow, a thin edge, slight Spanish accent | ELENA_0_3 |
| ROSA | the driver, 45 | female alto, fast, flat, rough | Ximena + Savannah |
| SAL | owner of the diner, 64 | old, a little high, rough, slow, American city | Wyatt |
| CONTA | keeps the books of the guns, 60 | thin tenor, dry throat, Spanish accent | Rodrigo + Cillian |
| NEPHEW | the guard with one earphone, 22 | young, light, bored, Spanish accent | Jett |
| GOYO | night worker at the docks, 50 | deep, soft hum, friendly | Gaspard |
| SPY | the red cap, 40 | medium, soft, exact, out of breath, neutral | Cillian |
| BIGMAN | the hand from the film, 45 | as deep as a man gets, slow | VARGO_0_3 |
| FRIDAY | only a voice on the phone | old, warm, clear, friendly, in no hurry, no accent | Thaddeus |
| COUNTER_M | counts the money, 60 | old, quiet, worn | VARGO_0_1 |
| COUNTER_F | counts the money, 50 | older woman, quiet, looks down | Ginevra |
| BETO | the man under the lamp | easy chest voice, Latin accent | Thiago |
| LOADER | loads the truck | rough, fed up | HERO_0_3 |
| NUEVO | the new one, 21 | young, breaking, fast | HERO_0_2 |
| TITO | has the key | dark, hard, impatient | Lorenzo |
| FLACO | the thin one | thin, high, quick | HERO_0_1 |
| RAFA | the third man in the yard | hoarse, flat | VARGO_0_4 |
| MEMO | waits in front | deep, slow, worried | Wyatt + Lorenzo |
| V1 | guard, pistol (V1) | plain, a little nasal | Minjun + Cillian |
| V2 | guard, pistol (V2) | light, clipped | Arjun |
| V3 | guard, pistol (V3) | dark, flat, slow to react | Gaspard + Thiago |
| V4 | guard, rifle (V4) | hard, clear, foreign | Wolfgang |
| V5 | guard, rifle (V5) | hoarse, the oldest of them | MARCO_0_2 |
| V6 | guard, rifle (V6) | bright, quick, strong accent | Chaitanya |
| V7 | the huge one, shotgun (V7) | very deep, growling | Wyatt |
| V8 | Vargo's bodyguard (V8) | cold, exact, British: the hired outsider | Rupert |
| DEALER | sells the guns | high for a man, greasy, talks too much | Lorenzo + Jett |
| CIVILIAN_M | man on the square | ordinary, light | Haoran |
| CIVILIAN_F | woman on the square | ordinary, bright | Leonor |
| RADIO | reads the news on Rosa's radio | neutral, clear, American, a morning voice | Savannah |

Other names that work: HERO BROTHER = YOU, UNKNOWN = ELENA, KINGPIN VOICE = FRIDAY, RED_CAP = SPY, MAN = BETO, PHONE = MEMO, ROOKIE = NUEVO, GUN_DEALER = DEALER, CIVILIAN = CIVILIAN_M, GUARD = NEPHEW, GUNMAN_A GUARD_A = V1, GUNMAN_B GUARD_B = V2, GUNMAN_C GUARD_C = V3, SOLDIER_A = V4, SOLDIER_B = V5, SOLDIER_C = V6, HEAVY = V7, BODYGUARD = V8.

## Why this engine

Tested here on this kind of computer (4 cores, no graphics card), with the same sentences:

| Engine | Licence | Sounds natural (guess of UTMOS, 1 to 5) | Work per second of speech | Memory | |
|---|---|---|---|---|---|
| ZONOS3-Mini | Apache-2.0 | 4.0 to 4.5 with most voices | about 1 CPU second | 1.7 GB | chosen: fast, right words, 192 numbers describe a voice, moods can be turned like knobs without changing the person |
| VoxCPM2 | Apache-2.0 | 2.3 to 4.3 | about 3.5 CPU seconds | 5.6 GB | too slow and big for 800 lines, but it can invent a voice from a description: it designed 16 voices (YOU, MARCO, VARGO, ELENA and others) |

Left out because of the licence or the size: OmniVoice, Higgs TTS 3, Breeze TTS 2, Voxtral, F5, XTTS, Fish S2 (not for games that earn money, or only with conditions), IndexTTS, NeuTTS-2E (conditions), DramaBox (19 GB, own licence), ZONOS3-Small (needs a big graphics card). Kokoro and other small ones are free but sound flat. Qwen3-TTS VoiceDesign (Apache-2.0) was not tested. ElevenLabs is forbidden in this project.

## Licences (read on the pages on 28 December 2026)

| Thing | Licence | Page |
|---|---|---|
| ZONOS3-Mini: weights, steering, shipped voices | Apache-2.0 | https://huggingface.co/Zyphra/ZONOS3-Mini |
| ZONOS3-Mini: code | MIT | https://github.com/Zyphra/ZONOS3-Mini |
| ZAC-1 (codes to sound) | Apache-2.0 | https://huggingface.co/Zyphra/ZAC-1 |
| VoxCPM2 (used once, to design voices from written descriptions) | Apache-2.0 | https://huggingface.co/openbmb/VoxCPM2 |
| Only for the checks: Parakeet TDT 0.6b v2 | CC-BY-4.0 | https://huggingface.co/istupakov/parakeet-tdt-0.6b-v2-onnx |
| Only for the checks: ECAPA voice print | Apache-2.0 | https://huggingface.co/speechbrain/spkrec-ecapa-voxceleb |
| Only for the checks: UTMOS22 | MIT | https://github.com/tarepan/SpeechMOS |

All of them allow a game that earns money. Nobody asks for a line of credit in the game. Nobody real was copied: every voice ships with the engine, was designed from a written description, or is a mix of the two. VoxCPM2 asks that sound made by AI is named as such; a good line for the credits:

> Voices: made with ZONOS3-Mini by Zyphra and VoxCPM2 by OpenBMB (both Apache-2.0). No real person was copied.

`engine.patch` is our small change to the server (MIT code): it can answer with codes instead of sound, and it keeps to the number of threads.

## Speed

About 1 CPU second per second of speech and take: speaking 0.6, making the sound 0.1, listening 0.35 (measured on a busy computer with 4 cores). All 807 lines are about 21 minutes of speech (estimate). `runs.json` in the folder of the lines says how long every run really took.

## What is weak

- **Only machines have judged these voices** (words, pitch, speaker print, a guess of how natural it sounds). Please let a person listen once: `listen.py --mp3`.
- One or two words alone are the hardest for the engine. It speaks them in front of a second sentence and cuts that off; a wrong one: `--redo`, or a longer line.
- The Spanish accent is light on purpose: turned up, words get lost.
- A shout is a loud, tense voice, not a scream; `Voice.lua` plays it louder and farther. A whisper is a whisper.
- No laughing, crying, breathing or singing. Goyo's hum is a spoken "hmm, hmm" without a melody: a real recording would be better.
- `listen.py` finds words that are wrong, it does not hear whether the acting fits the scene. Lines whose stage direction has no word the tools know get their notes in `play.json`.
- Another kind of processor can give slightly other takes from the same seed. Keep `~/voice_studio/lines` of the computer that made them: all later changes should be made there.
