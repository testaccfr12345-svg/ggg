#!/usr/bin/env python3
"""play.py PLACE.rbxl [options] : plays the place without a screen and tells what went wrong.

  play.py game.rbxl --secs 10                              just run it, pictures at the end, short verdict
  play.py game.rbxl --quick --client bot.lua@1 --secs 30   only the logic, nothing is drawn: 10 to 20 times faster, no pictures
  play.py game.rbxl --shots 1,3,5 --tap 448,250@2          pictures at these seconds, a finger at device point 448,250 at second 2
  play.py game.rbxl --watch 8 --secs 6 --video             8 pictures a second -> contact sheet + mp4
Times count from the start of Play and are game time (every frame is 1/30 s, however long it takes to draw), --real = real time.
Bot scripts (--client, --server) get the helpers T of tools/bot.lua in front (T.equip, T.fire, T.look, T.go, T.soldier, T.stop ...).
T.snap("name") in a bot names a moment: the nearest picture (--watch, --shots) is also saved as name.png.
Exit code: 0 all right, 1 a script error (or the bot called error), 2 it could not run.
"""
import argparse, hashlib, json, math, os, re, shutil, subprocess, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core
from core import CH1, RUNS, Trouble

# how much is drawn. Everything but normal and best takes the small textures (assets.py small())
def _look(**k):
    return {"RUSTUDIO_PERF_" + a.upper(): v for a, v in k.items()}


LOOKS = {"fast": _look(quality="manual", detail="low", shadows="off", ssao="off", bloom="off", resolution="50"),  # buttons and words: no lamps, the world at half size
         "light": _look(quality="manual", shadows="off", ssao="off"),  # tests: lamps without shadows, small textures
         "normal": _look(quality="manual", shadows="reduced", ssao="off"),  # near the real thing
         "best": _look(quality="manual")}
QUICK = _look(quality="manual", detail="low", shadows="off", ssao="off", bloom="off", resolution="25")  # nothing is drawn: no light calculation either
DEVICES = json.loads((Path(__file__).parent / "devices.json").read_text())
ROUND = lambda v: math.floor(v + 0.5)


def screen(device, scale):
    """window size and the box of the device's screen inside of it (measured, see README)"""
    d = DEVICES[device]
    w, h = d["size"]
    l, t, r, b = d["frame"] or (0, 0, 0, 0)
    pad = 17 if d["frame"] else 0
    W, H = math.ceil((w + l + r) * scale - 1e-6) + 2 * pad, math.ceil((h + t + b) * scale - 1e-6) + 2 * pad
    k = min((W - 2 * pad) / (w + l + r), (H - 2 * pad) / (h + t + b))
    x, y = ROUND(W / 2 - (w + l + r) * k / 2 + l * k), ROUND(30 + H / 2 - (h + t + b) * k / 2 + t * k)
    return W + 8, H + 32, (x, y, x + ROUND(w * k), y + ROUND(h * k))


def times(text):
    return [float(x) for x in text.split(",") if x]


def at(text):
    """WHAT@SECONDS -> (what, seconds). Without @ = at once"""
    what, _, t = text.rpartition("@")
    return (what, float(t)) if what else (text, 0.2)


# ---------------------------------------------------------------- reading the log
def sources():
    import build
    return {"/".join(s["parent"][-1:] + [s["name"]]): s["file"] for s in build.scripts(True)}


class Log:
    """splits the Output: errors, warnings, prints. Only what our scripts say counts"""
    NOISE = re.compile(r"Checking the Roblox session|signed out|^Sky:|Physics solver|CoreScripts:|Reflection database|Default player scripts|Character:|Character body|▶ Play|■|weak-GPU|\[shot\]|^Opened ")

    def __init__(s, text):
        s.names = {}
        for k, f in sources().items():
            s.names[k.split("/")[-1]] = f
        s.errors, s.warnings, s.prints, s.missing, s.doctor = [], [], [], [], None
        last = None
        for line in text.splitlines():
            m = re.match(r"(Error|Warn|Info): ?(.*)", line)
            if not m:
                if last is not None and line.strip() and not line.startswith("[shot]"):
                    last[-1] += "\n" + line
                continue
            kind, body = m[1], m[2]
            if "DOCTOR {" in body:
                s.doctor = json.loads(body.split("DOCTOR ", 1)[1].rsplit("  \u2014  ", 1)[0])
                last = None
                continue
            a = re.findall(r"asset (\d{6,})|assetid://(\d{6,})|[?&]id=(\d{6,})", body)
            if re.search(r"not in the cache or the local|Failed to load|failed to load", body):
                s.missing += [next(x for x in y if x) for y in a]
                last = None
                continue
            if s.NOISE.search(body):
                last = None
                continue
            last = {"Error": s.errors, "Warn": s.warnings, "Info": s.prints}[kind]
            last.append(s.pretty(body))

    def pretty(s, body):
        def path(m):
            f = s.names.get(m[1].split(".")[-1])
            return f"{f}:{m[2]}" if f else m[0]
        body = re.sub(r"((?:[\w ]+\.)*[\w ]+):(\d+)", path, body)
        return body.replace("harness:", "bot:")

    @staticmethod
    def dedupe(lines):
        out = {}
        for l in lines:
            k = re.sub(r"\d+\.\d+|0x[0-9a-f]+", "#", l)
            out.setdefault(k, [l, 0])[1] += 1
        return [(l, n) for l, n in out.values()]


def lost(ids, doctor, report):
    """[text] of every asset the game wanted and we do not have: from the log, from the doctor script, from the engine's own list"""
    import assets
    from core import Table
    names = {str(e["id"]): n for n, e in Table().d.items()}
    out = {}
    for i in ids:
        if not assets.there(i):
            out[i] = "did not load"
    for i, where in ((doctor or {}).get("ids") or {}).items():
        if not assets.there(i):
            out[i] = "used by " + where
    inside = []
    for x in (report or {}).get("ids", []):
        if x["id"].startswith("rbxtemp"):  # lies in the place (build.py --phone)
            if x["status"] == "failed":
                inside.append(f"a file inside the place can not be shown: {x['id'][:60]} used by {x['example']} ({x['why']})")
            continue
        i = re.search(r"\d{5,}", x["id"])
        if x["status"] == "failed" and i:
            out[i[0]] = f"used by {x['example']} ({x['why'].split(':')[0] if assets.there(i[0]) else 'not in the store'})"
    res = inside + [f"{names.get(i, 'unknown asset')} ({i}) {t}" for i, t in out.items()]
    for f, where in ((doctor or {}).get("fonts") or {}).items():
        family, weight, style = f.split("|")
        file = core.HOME / f".local/share/rustudio/studio/content/fonts/families/{family}.json"
        if not file.exists():
            continue
        faces = [x for x in json.loads(file.read_text())["faces"] if x["style"] == style] or json.loads(file.read_text())["faces"]
        face = next((x for x in faces if x["weight"] == int(weight)), None)
        if face is None:
            res.append(f"font {family} has no weight {weight}, used by {where}")
        else:
            i = re.match(r"rbxassetid://(\d+)", face["assetId"])
            if i and not assets.there(i[1]):
                res.append(f"font {family} {face['name']} ({i[1]}) used by {where}: text has the wrong width. tools/assets.py font {i[1]} {family}_{face['name'].replace(' ', '')}")
    return res


# ---------------------------------------------------------------- pictures
def sheet(files, out, width=1500, labels=None):
    from PIL import Image, ImageDraw
    pics = [Image.open(f).convert("RGB") for f in files]
    if not pics:
        return None
    w, h = pics[0].size
    n = len(pics)
    cols = max(1, min(n, math.ceil(math.sqrt(n * 1.6 * h / w)) if n > 3 else n))
    k = min(1.0, width / (cols * w))
    cw, ch = int(w * k), int(h * k)
    s = Image.new("RGB", (cols * (cw + 4), math.ceil(n / cols) * (ch + 4)), (40, 40, 40))
    for i, p in enumerate(pics):
        x, y = (i % cols) * (cw + 4), (i // cols) * (ch + 4)
        s.paste(p.resize((cw, ch), Image.LANCZOS) if k < 1 else p, (x, y))
        t = (labels or [Path(f).stem for f in files])[i]
        d = ImageDraw.Draw(s)
        d.rectangle([x, y, x + 7 * len(t) + 6, y + 14], fill=(0, 0, 0))
        d.text((x + 3, y + 1), t, fill=(255, 230, 120))
    s.save(out, quality=88)
    return out


def video(files, out, fps):
    lst = Path(out).with_suffix(".txt")
    lst.write_text("".join(f"file '{f}'\nduration {1 / fps:.5f}\n" for f in files))
    r = subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", str(lst), "-vf", "pad=ceil(iw/2)*2:ceil(ih/2)*2", "-r", str(max(fps, 1)), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20", str(out)], capture_output=True, text=True)
    lst.unlink()
    if r.returncode:
        raise Trouble("ffmpeg: " + r.stderr[-400:])
    return out


HEAD = (Path(__file__).parent / "bot.lua").read_text().rstrip("\n") + "\n"
HEAD_LINES = HEAD.count("\n")


def bot_file(code, folder, name, start):
    f = folder / name
    f.write_text(HEAD[:-1] + f" T.start = {start}\n" + code)
    return f


def run(place, secs=None, device="iphone_11", scale=0.5, size=None, shots=None, watch=0, make_video=False, quick=False, real=False, fps=30,
        client=(), server=(), tap=(), hold=(), drag=(), key=(), typed=(), wheel=(), out=None, core_ui=False, online=False, limit=600, wait=1200, extra=(), lag=0, look="light", lead=0.5):
    """does one run, returns a dict: ok, errors, warnings, prints, missing, shots, folder, frames"""
    place = Path(place).resolve()
    if not place.exists():
        raise Trouble(f"{place} does not exist (tools/build.py makes it)")
    folder = Path(out) if out else RUNS / f"{place.stem}_{time.strftime('%H%M%S')}_{os.getpid()}"
    folder = folder.resolve()
    folder.mkdir(parents=True, exist_ok=True)
    acts = []
    for flag, items in (("--click", tap), ("--lhold", hold), ("--ldrag", drag), ("--key", key), ("--type", typed), ("--wheel", wheel)):
        for x in items:
            acts += [flag, x]
    last = 0.0
    for side, items in (("client", client), ("server", server)):
        for i, x in enumerate(items):
            what, t = at(x)
            code = Path(what).read_text() if "\n" not in what and len(what) < 300 and Path(what).exists() else what
            if what.endswith(".lua") and not Path(what).exists():
                raise Trouble(f"{what} does not exist")
            acts += ["--luau", side, f"{bot_file(code, folder, f'bot_{side}{i or str()}.lua', t)}@{t}"]
    marks = sorted(set(shots or []))
    doctor = (Path(__file__).parent / "doctor.lua")
    if watch:
        end = secs or (max(marks) if marks else 5)
        marks = sorted(set(marks) | {round(i / watch, 3) for i in range(1, int(end * watch) + 1)})
    if secs is None:
        secs = max(marks) if marks else 5
    marks = [m for m in marks if m <= secs + 1e-6]
    if not marks:
        marks = [secs]
    drawn = 0.0  # seconds of the game somebody looks at: only those are drawn (shutter.lua)
    upto = 0.0
    for m in marks:
        drawn += max(0.0, min(secs, m + 0.12) - max(upto, m - (lead or 0)))
        upto = m + 0.12
    if lead is not None and not quick and not real and drawn < 0.75 * secs:
        f = folder / "shutter.lua"
        f.write_text(f"local SHOTS, LEAD, START = {{ {', '.join(f'{m:g}' for m in marks)} }}, {lead:g}, 0.03\n" + (Path(__file__).parent / "shutter.lua").read_text())
        acts += ["--luau", "client", f"{f}@0.03"]
    if device and device != "none":
        if device not in DEVICES:
            raise Trouble(f"no device {device}. Some: iphone_11 iphone_14 iphone_7 iphone_16_pro_max samsung_galaxy_a06 ipad_10th_generation hd_720 hd_1080 average_windows")
        W, H, box = screen(device, scale)
        view = ["--window", f"{W}x{H}", "--device", device]
    else:
        W, H = map(int, (size or "844x390").split("x"))
        view, box = ["--window", f"{W}x{H}"], None
    cmd = [str(core.ENGINE), str(place), "--headless", "--play-only", "--no-plugins", "--from-play", *view, *acts, *extra]
    cmd += [] if real else ["--fixed-dt", f"1/{fps}"]
    cmd += ["--rtt", str(lag)] if lag else []
    cmd += ["--show-core-ui"] if core_ui else []
    if quick:
        cmd += ["--no-render"]
    else:  # the run ends with its last picture
        cmd += ["--shots", ",".join(f"{m:g}" for m in marks + ([secs] if marks[-1] < secs else [])), "--screenshot", str(folder / "s.png")]
    if secs > 0.6:
        cmd += ["--luau", "client", f"{doctor}@{secs - 0.1:g}"]
    cmd += ["--seconds", f"{secs + 1:g}" if not quick else f"{secs:g}", "--log", str(folder / "log.txt"), "--result", str(folder / "result.json")]
    e = core.env(online, {"RUSTUDIO_ASSET_REPORT": str(folder / "assets.json"), "RUSTUDIO_CORE_SCRIPTS": "1" if core_ui else "0", **(QUICK if quick else LOOKS[look])})
    if quick or look in ("fast", "light"):
        import assets
        e["RUSTUDIO_LOCAL_ASSETS"] = str(assets.small())
    habit = f"{place.stem} {'quick' if quick else look}"  # how much memory this place took the last time
    job = hashlib.md5(json.dumps([str(place), list(client), list(server), list(tap), list(hold), list(drag), list(key), list(typed), device, scale, size, watch, marks if not quick else 0, quick, look]).encode()).hexdigest()
    slot = core.Slot("cheap" if quick else "render", f"play {place.name}", wait, core.peak(habit), rank=2 if watch and not quick else 1 if secs > (90 if quick else 40) else 0, job=job)
    t0 = time.time()
    try:
        with open(folder / "engine.txt", "w") as f:
            p = subprocess.Popen(cmd, env=e, stdout=f, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, cwd=str(folder), pass_fds=(slot.fileno(),), start_new_session=True)
            slot.note(who=f"play {place.name}", pid=p.pid)
            most, code = 0, None
            try:
                while code is None:
                    try:
                        code = p.wait(0.3)
                    except subprocess.TimeoutExpired:
                        most = max(most, core.rss_mb(p.pid))
                        if time.time() - t0 > limit:
                            core.stop_pid(p.pid)
                            raise Trouble(f"the run was not over after {limit} s (--limit), it was stopped. Log: {folder}/engine.txt")
            except BaseException:
                core.stop_pid(p.pid)
                raise
    finally:
        slot.close()
    took = time.time() - t0
    res = json.loads((folder / "result.json").read_text()) if (folder / "result.json").exists() else {}
    if most:
        core.peak(habit, most)
    killed = not res and code == -9  # out of memory: the pictures it already took are still good
    if not res and not killed:
        raise Trouble(f"the engine ended without a result (code {code}): " + (folder / "engine.txt").read_text()[-800:])
    if not (folder / "log.txt").exists():
        o = res.get("output") or ""
        (folder / "log.txt").write_text(o if isinstance(o, str) else "\n".join(x if isinstance(x, str) else json.dumps(x) for x in o))
    log = Log((folder / "log.txt").read_text())
    for l in (log.errors, log.warnings, log.prints):  # line numbers of the bot = of its own file
        l[:] = [re.sub(r"bot:(\d+)", lambda m: f"bot:{int(m[1]) - HEAD_LINES}" if int(m[1]) > HEAD_LINES else m[0], x) for x in l]
    pics = []
    if not quick:
        from PIL import Image
        for m in marks:
            f = folder / f"s-{m:g}s.png"
            if not f.exists():
                continue
            g = folder / f"t{m:07.3f}.png"
            with Image.open(f) as im:
                (im.convert("RGB").crop(box) if box else im.convert("RGB")).save(g)
            f.unlink()
            pics.append((m, g))
        for f in list(folder.glob("s-*.json")) + list(folder.glob("s-*.png")):
            f.unlink()
    r = {"folder": folder, "errors": log.dedupe(log.errors), "warnings": log.dedupe(log.warnings), "prints": log.prints, "missing": lost(set(log.missing), log.doctor, json.loads((folder / "assets.json").read_text()) if (folder / "assets.json").exists() else None), "shots": pics,
         "frames": res.get("frames", {}), "ended": res.get("ended"), "value": res.get("end_test_value"), "took": took, "secs": secs, "mb": max(most, (res.get("process") or {}).get("peak_rss_mb", 0)), "sheet": None, "video": None}
    for l in log.prints:  # named moments of the bot
        m = re.search(r"SNAP (\w+) ([\d.]+)", l)
        if m and pics:
            shutil.copy(min(pics, key=lambda p: abs(p[0] - float(m[2])))[1], folder / f"{m[1]}.png")
    if len(pics) > 1:
        r["sheet"] = sheet([p for _, p in pics][:60] if len(pics) <= 60 else [pics[int(i * len(pics) / 60)][1] for i in range(60)], folder / "sheet.jpg",
                           labels=[f"{m:g} s" for m, _ in (pics if len(pics) <= 60 else [pics[int(i * len(pics) / 60)] for i in range(60)])])
    if make_video and len(pics) > 1:
        r["video"] = video([p for _, p in pics], folder / "run.mp4", watch or 8)
    r["ok"] = not r["errors"]
    if killed:
        raise Trouble(f"the machine ran out of memory and killed the run (it had {most} MB). It waits for more free memory the next time. " +
                      (f"{len(pics)} of {len(marks)} pictures were done: {r['sheet'] or pics[0][1]}" if pics else "No picture was done yet."))
    return r


def tell(r, show=12, prints=True):
    f = r["frames"]
    if prints:
        for l in r["prints"][:200 if show > 50 else 40]:
            print("  |", l[:300])
        if len(r["prints"]) > 40 and show <= 50:
            print(f"  | ... {len(r['prints']) - 40} more lines in log.txt")
    for title, l in (("ERROR", r["errors"]), ("warning", r["warnings"])):
        for text, n in l[:show]:
            print(f"{title}{f' x{n}' if n > 1 else ''}: {text[:700]}")
        if len(l) > show:
            print(f"... {len(l) - show} more {title.lower()}s")
    for x in r["missing"][:show]:
        print("MISSING asset:", x)
    if len(r["missing"]) > show:
        print(f"... {len(r['missing']) - show} more missing assets")
    print(f"{'BAD' if not r['ok'] else 'OK, but assets are missing' if r['missing'] else 'OK'}: {len(r['errors'])} errors, {len(r['warnings'])} warnings, {len(r['missing'])} missing assets | {r['secs']:g} s game in {r['took']:.1f} s | work per frame {f.get('mean_work_ms', 0):.1f} ms, p99 {f.get('p99_ms', 0):.0f}, worst {f.get('max_ms', 0):.0f} | {r['mb']:.0f} MB")
    if r["sheet"]:
        print("sheet:", r["sheet"])
    elif r["shots"]:
        print("picture:", ", ".join(str(p) for _, p in r["shots"]))
    if r["video"]:
        print("video:", r["video"])
    print("folder:", r["folder"])


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("place")
    p.add_argument("--secs", type=float, help="length in game seconds (default: the last picture, else 5)")
    p.add_argument("--quick", "--no-render", action="store_true", help="nothing is drawn, only the logic")
    p.add_argument("--device", default="iphone_11", help="iphone_11 (default), iphone_14, iphone_7, samsung_galaxy_a06, ipad_10th_generation, hd_720, hd_1080 ... or none")
    p.add_argument("--scale", type=float, default=0.5, help="size of the pictures: 0.5 = 448x207 on an iPhone 11 (default), 1 = 896x414, 2 = its real pixels")
    p.add_argument("--size", help="with --device none: WxH of the window")
    p.add_argument("--look", choices=LOOKS, default="light", help="fast = no lamps, half size world (buttons, words); light (default) = lamps, no shadows, small textures; normal = near the real thing; best = everything, slow, for pictures people look at")
    p.add_argument("--best", dest="look", action="store_const", const="best")
    p.add_argument("--fast", dest="look", action="store_const", const="fast")
    p.add_argument("--normal", dest="look", action="store_const", const="normal")
    p.add_argument("--shots", type=times, help="1,2.5,4")
    p.add_argument("--lead", type=float, default=0.5, help="the world is only drawn so many seconds before each picture (default 0.5, saves two thirds of the time). Smoke, steam or falling rain in the picture: 1.5")
    p.add_argument("--every-frame", dest="lead", action="store_const", const=None, help="draw all frames")
    p.add_argument("--watch", type=float, default=0, help="so many pictures a second")
    p.add_argument("--video", action="store_true", help="also an mp4 (with --watch)")
    p.add_argument("--fps", type=int, default=30, help="frames of a game second (default 30)")
    p.add_argument("--real", action="store_true", help="real time instead of game time")
    p.add_argument("--client", action="append", default=[], metavar="FILE@S", help="Luau bot on the client (a file, or the code itself)")
    p.add_argument("--server", action="append", default=[], metavar="FILE@S")
    p.add_argument("--tap", action="append", default=[], metavar="X,Y@S", help="finger (phone) or mouse, in device points")
    p.add_argument("--hold", action="append", default=[], metavar="X,Y@S:LONG")
    p.add_argument("--drag", action="append", default=[], metavar="X1,Y1>X2,Y2@S")
    p.add_argument("--key", action="append", default=[], metavar="NAME@S[:LONG]", help="W, Space, Num1, ArrowUp ...")
    p.add_argument("--type", action="append", default=[], metavar="TEXT@S")
    p.add_argument("--wheel", action="append", default=[], metavar="N@S")
    p.add_argument("--lag", type=int, default=0, help="round trip time of the network in ms")
    p.add_argument("--core-ui", action="store_true", help="with Roblox's own buttons (tool row, menu, chat): 5 s slower")
    p.add_argument("--online", action="store_true", help="may load things from Roblox")
    p.add_argument("--out", help="folder for log and pictures")
    p.add_argument("--limit", type=float, default=600, help="stop it after so many real seconds")
    p.add_argument("--wait", type=float, default=1200, help="wait so long for a free engine")
    p.add_argument("--all", action="store_true", help="print everything the scripts printed")
    p.add_argument("extra", nargs="*", help="after --: more flags for the engine")
    a = p.parse_args()
    r = run(a.place, a.secs, a.device, a.scale, a.size, a.shots, a.watch, a.video, a.quick, a.real, a.fps, a.client, a.server, a.tap, a.hold, a.drag, a.key, a.type, a.wheel, a.out, a.core_ui, a.online, a.limit, a.wait, a.extra, a.lag, a.look, a.lead)
    tell(r, 1000 if a.all else 12)
    return 0 if r["ok"] else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Trouble as e:
        print("ERROR", e)
        sys.exit(2)
