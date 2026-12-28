# Films and scenes

Two players, one frame around both:

| | what | written as |
|---|---|---|
| `RS.Stage` | every scene of the missions | a list in `src/missions/<ID>_Scenes.lua` |
| `RS.Film` | the intro film LIGHT (125 s) and picture 5 `home` | numbers out of `film/lab` |
| `RS.SceneShell` | camera, bars, black, SKIP, and one clean-up that always runs | used by both |

`Stage.play("intro")` starts the film too, so whoever wants a scene only needs Stage.

## Write a scene in ten minutes

1. Copy `labscene` out of `src/missions/LAB_Scenes.lua` into `src/missions/M4_Scenes.lua`. Every word is explained in the head of `src/shared/Stage.lua`.
2. `cast`: who stands on which mark. The copies come from `RS.People`, the real man of the mission is out of sight meanwhile.
3. Write what is said. **No times for pictures:** a shot stays until the next one, a `line` takes as long as its voice, `over = 0.3` lets the next picture cut into the end of his words.
4. Look at it without playing the mission:

```
python3 film/tools/preview.py scene church /tmp/church.mp4 --map Map_M4
```

It writes `church.mp4` and `church.jpg` (one page of small pictures with their seconds). `--quick` draws nothing and only tells what is wrong, in half a minute.

What makes these block people look good:

- Use the ready pictures first: `close`, `half`, `over`, `two`. They keep block arms out of the frame and stay on one side of the two people.
- Face: 24 to 30 degrees, camera at the height of the eyes or a little lower. Hands: from above, 28 degrees.
- One thought, one move. Eyes first, then the head, the chest a third of a second later, the feet last. Between the moves he stands still and breathes.
- Hands belong to things: a cup, a table, a belt. Empty hands hang down.
- The chest never turns against the legs: `turn` and `walk` take care of that, `look` only moves the head.
- Cut while something moves, or when a word lands. A shot shorter than 1.2 s only in a fight.
- `hand = .1` for quiet pictures, `.3` when somebody hides and watches, `0` for a thing that lies there.

Three kinds: `mode = "film"` (our camera, bars), `"eyes"` (he stands, his look is led and is his own again), `"free"` (nothing is taken from him, people act and talk around him).

SKIP: the first tap shows the word, the second one skips. `skip = false` only for scenes under five seconds.

## The film LIGHT

| file | what |
|---|---|
| `lab/light.py` | the final cut: every shot as a function of the time. Camera, acting, words, faces, sounds |
| `src/shared/Shots Subs Cues CutData.lua` | written by `python3 film/lab/light.py write`, never by hand |
| `src/shared/FilmLook.lua` | air and lamps of every shot |
| `src/shared/FilmThings.lua` | everything that is not a person: roll door, car, lamp, knife, chain, phone |
| `src/shared/FilmFx.lua` | fire, smoke, sparks, rain on the window, streaks on the road |
| `src/missions/M1_Words.lua` | the lines (M1_MARCO_.., M1_VARGO_..) and the two messages. `LIGHT_Data.lua`: the caption and the clock |

```
cd film/lab
python3 light.py sheet out.png S03@4.2 S14@2.7     pictures of the block version, seconds inside the shot
python3 light.py video out.mp4 40 60 12            moving
python3 light.py check                             jumps, necks, twisted chests
python3 light.py write                             new tables for the game
```

The lab needs motion clips (CMU motion capture, `lab/paths.py` says where) that are not in this repo.

In the real engine:

```
python3 film/tools/preview.py stills out.jpg S02@3.4 S14@2.7
python3 film/tools/preview.py stills out.jpg S02@3.4 S02@3.4+torch.bright=4 S02@3.4+air.Exposure=.2    light is found by looking
python3 film/tools/preview.py film out.mp4 40 60 --fps 15          a piece as mp4
python3 film/tools/preview.py sound LIGHT.wav                      what one hears, in real time (2 minutes)
python3 film/tools/preview.py whole LIGHT.mp4                      everything in six runs, with LIGHT.wav under it, and one picture of every shot
python3 film/tools/preview.py scene home out.mp4 8
```

Under 15 pictures a second the clock of the engine goes slower than the film: never below that.

`film/tools/test_stage.py` plays the scenes of the LAB to the end, throws them away in the middle, pauses them, skips them with keys and with fingers, and counts what stays behind.

## The sets

`build/40_film_sets.lua` makes `RS.Sets`: `ShopClean`, `ShopBurnt` (Marco's shop, 0 = middle of the roll door on the sidewalk, in Map_M1 at `CFrame.new(18.05, 0, -60)`), `FilmRoom`, `FilmCar`, `Bits` (small things). Maps may clone them.

The models of `film/sets` are made in Blender without a screen:

```
cd film/sets/make
PY=<python with bpy>
python3 ../../../tools/seat.py --mb 1500 -- $PY -W ignore pickup.py shape bake paint write
python3 ../../../tools/seat.py --mb 1500 -- $PY -W ignore bits.py shape bake paint write
python3 look.py out.jpg w=620 h=400 cols=2 man Pickup:35:12        look at it without the engine
python3 register.py                                                into the table of assets + looks.json
```

Sources of the surfaces: `film/sets/CREDITS_film.md`.
