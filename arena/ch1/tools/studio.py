#!/usr/bin/env python3
"""studio.py: one engine window to work in, without a screen. Between two commands it is frozen: it costs no processor time and the game stands still.

  studio.py start NAME PLACE.rbxl [--device iphone_11|none] [--scale 0.5] [--quick]     NAME = any short word, it is YOUR window
  studio.py lua NAME FILE.lua | -e CODE  [--on edit|client|server]     runs Luau, prints what it says (client and server get the helpers T of bot.lua)
  studio.py play NAME        press Play          studio.py edit NAME        press Stop
  studio.py run NAME 2.5     let the game run for 2.5 seconds
  studio.py tap NAME MainMenu.Canvas.Play   or   448,207               a finger on a button (by its place in PlayerGui) or a point
  studio.py key NAME W:0.5 Space                                       keys, with how long they are held
  studio.py shot NAME [OUT.png] [--at X,Y,Z --look X,Y,Z] [--frame Workspace.Map.Car] [--fov 70] [--scale 1]
                             a picture: in Play what the player sees, in Edit from any place you like
  studio.py log NAME         errors, warnings, prints since the last time
  studio.py save NAME FILE.rbxl     studio.py open NAME PLACE.rbxl     studio.py list     studio.py stop NAME
A window nobody used for 2 minutes is closed when somebody else waits for one.

In Python:  from studio import Game
            with Game("game.rbxl") as g:
                g.play(); g.tap("MainMenu.Canvas.Play"); g.run(1); g.shot("chapters.png"); print(g.lua("return workspace:GetAttribute('MapReady')", "server"))
"""
import argparse, fcntl, json, os, re, signal, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core, play
from core import Client, Trouble, LuaError

WINDOWS = core.SLOTS / "windows"
BOT = (Path(__file__).parent / "bot.lua").read_text().rstrip("\n") + "\n"
BOT_LINES = BOT.count("\n")
SHUTTER = (Path(__file__).parent / "shutter.lua").read_text()


def _freeze(pid, on):
    try:
        os.kill(pid, signal.SIGSTOP if on else signal.SIGCONT)
    except ProcessLookupError:
        pass


class Game:
    """an engine window. Game(place) starts one and closes it at the end of `with`; Game.find(name) takes a running one of the command line"""

    def __init__(s, place, device="iphone_11", scale=0.5, quick=False, name=None, size="844x390", fps=30, online=False, wait=1200, core_ui=False, look="light"):
        place = Path(place).resolve()
        if not place.exists():
            raise Trouble(f"{place} does not exist")
        args, box = ["--fixed-dt", f"1/{fps}"], None
        if device and device != "none":
            if device not in play.DEVICES:
                raise Trouble(f"no device {device}")
            W, H, box = play.screen(device, scale)
            size, args = f"{W}x{H}", args + ["--device", device]
        if core_ui:
            args.append("--show-core-ui")
        log = core.RUNS / f"studio_{name or os.getpid()}.log"
        extra = {"RUSTUDIO_CORE_SCRIPTS": "1" if core_ui else "0", **(play.QUICK if quick else play.LOOKS[look])}
        if quick or look in ("fast", "light"):
            import assets
            extra["RUSTUDIO_LOCAL_ASSETS"] = str(assets.small())
        s.w = core.Window(place, kind="cheap" if quick else "render", size=size, args=args, who=f"studio {name or place.name}", wait=wait, online=online, extra=extra, name=name, log=log)
        s.pid, s.c = s.w.proc.pid, s.w
        s.d = {"name": name, "pid": s.pid, "port": s.w.port, "place": str(place), "box": box, "device": device, "scale": scale, "quick": quick, "playing": False, "seen": 0, "log": str(log)}
        s.lock = None
        _freeze(s.pid, True)

    @classmethod
    def find(cls, name):
        f = WINDOWS / f"{name}.json"
        if not f.exists():
            raise Trouble(f"no window '{name}'. Start one: studio.py start {name} PLACE.rbxl")
        d = json.loads(f.read_text())
        if not core.alive(d["pid"]):
            f.unlink(missing_ok=True)
            raise Trouble(f"the window '{name}' is gone (closed because somebody else waited, or it crashed: {d['log']}). Start it again")
        g = cls.__new__(cls)
        g.w, g.d, g.pid, g.lock, g.c = None, d, d["pid"], None, None
        return g

    def _save(s):
        if s.d["name"]:
            WINDOWS.mkdir(parents=True, exist_ok=True)
            (WINDOWS / f"{s.d['name']}.json").write_text(json.dumps(s.d))

    # one command at a time per window: wake up, do it, freeze
    def _do(s, fn):
        if s.d["name"]:
            WINDOWS.mkdir(parents=True, exist_ok=True)
            s.lock = open(WINDOWS / f"{s.d['name']}.lock", "w")
            fcntl.flock(s.lock, fcntl.LOCK_EX)
        _freeze(s.pid, False)
        try:
            if s.c is None:
                s.c = Client(s.d["port"])
            return fn(s.c)
        except (ConnectionError, OSError) as e:
            raise Trouble(f"the engine does not answer ({e}), log: {s.d['log']}")
        finally:
            _freeze(s.pid, True)
            s._save()
            if s.lock:
                s.lock.close()
                s.lock = None

    def lua(s, code, on=None, timeout=300):
        """returns the first value the code returns (all printed lines in g.printed). on = edit, client or server"""
        on = on or ("client" if s.d["playing"] else "edit")
        head = BOT if on != "edit" else ""
        lines = BOT_LINES if head else 0
        fix = lambda t: re.sub(r"\bmcp:(\d+)", lambda m: f"line {int(m[1]) - lines}", t)
        try:
            printed, back = s._do(lambda c: c.lua(head + code, on, timeout))
        except LuaError as e:
            t = str(e)
            try:
                d = json.loads(t)
                s.printed = [fix(x) for x in d.get("output", [])]
                t = "\n".join(s.printed + [d.get("error", t)])
            except ValueError:
                pass
            raise LuaError(fix(t)) from None
        s.printed = [fix(x) for x in printed]
        s.back = back
        return back[0] if back else None

    def play(s):
        s._do(lambda c: c.call("play", {"mode": "play"}))
        s.d["playing"] = True
        s._save()
        if not s.d["quick"]:  # the world is only drawn when somebody looks (shutter.lua)
            code = SHUTTER.replace("not wanted(os.clock() - t0 + START)", "not shared.BotOpen")
            s._do(lambda c: c.lua("shared.BotOpen = false local SHOTS, LEAD, START = {}, 0, 0\n" + code, "client"))

    def edit(s):
        s._do(lambda c: c.call("stop"))
        s.d["playing"] = False
        s._save()

    def run(s, seconds, lead=0.5):
        """lets time pass. The world is drawn only in the last `lead` seconds: enough for a picture after it"""
        code = f"task.wait({seconds})"
        if s.d["playing"] and not s.d["quick"]:
            code = f"shared.BotOpen = false task.wait({max(0, seconds - lead)}) shared.BotOpen = true task.wait({min(seconds, lead)})"
        s._do(lambda c: c.lua(code, "client" if s.d["playing"] else "edit", 600))

    def where(s, path):
        """middle of a GuiObject in device points"""
        r = s.lua(f"""local o = T.gui({json.dumps(path)}) if not o then error("no gui '" .. {json.dumps(path)} .. "'") end
if not o:IsA("GuiObject") then error(o:GetFullName() .. " is a " .. o.ClassName) end
local seen = o.Visible local p = o.Parent while p and p:IsA("GuiObject") do seen = seen and p.Visible p = p.Parent end
local a = game:GetService("GuiService"):GetInsetArea(Enum.ScreenInsets.None).Min
local m = o.AbsolutePosition + o.AbsoluteSize / 2 - Vector2.new(a.X, a.Y)
return {{ m.X, m.Y, seen, o.AbsoluteSize.X, o.AbsoluteSize.Y }}""", "client")
        return r

    def tap(s, what, y=None):
        if y is not None:
            x = what
        elif re.fullmatch(r"-?[\d.]+,-?[\d.]+", str(what)):
            x, y = map(float, what.split(","))
        else:
            r = s.where(what)
            if not r[2]:
                raise Trouble(f"{what} is not visible")
            x, y = r[0], r[1]
        s._do(lambda c: c.call("send_input", {"steps": [{"click": [x, y]}]}))
        return x, y

    def key(s, name, hold=0.0):
        s._do(lambda c: c.call("send_input", {"steps": [{"key": name, "hold": hold} if hold else {"key": name}]}))

    def shot(s, out=None, at=None, look=None, frame=None, fov=None):
        """a picture. In Edit: at + look = place the camera, frame = an instance path to look at"""
        if s.d["quick"]:
            raise Trouble("this window draws nothing (--quick)")
        out = Path(out) if out else core.RUNS / f"{s.d['name'] or 'shot'}_{time.strftime('%H%M%S')}.png"
        out = out.resolve()
        out.parent.mkdir(parents=True, exist_ok=True)
        raw = out.with_suffix(".raw.png")
        if at is not None and s.d["playing"]:
            raise Trouble("a free camera only works in Edit (studio.py edit NAME)")
        if at is not None:
            import math
            d = [look[i] - at[i] for i in range(3)]
            yaw, pitch = math.degrees(math.atan2(-d[0], -d[2])), math.degrees(math.atan2(d[1], math.hypot(d[0], d[2])))
            cam = {"position": list(at), "yaw": yaw, "pitch": pitch}
            if fov:
                cam["fov"] = fov
            s._do(lambda c: (c.call("set_camera", cam), c.lua("task.wait(0.2)", "edit")))
        if frame:
            s._do(lambda c: c.call("frame_shot", {"target": frame, "path": str(raw)}))
        elif not s.d["playing"]:
            s._do(lambda c: c.call("screenshot", {"path": str(raw)}))
        else:
            s._do(lambda c: (c.lua("if shared.BotOpen == false then shared.BotOpen = true task.wait(0.3) end", "client"), s._window(c, raw)))
        from PIL import Image
        with Image.open(raw) as im:
            im = im.convert("RGB")
            box = s.d["box"]
            if box and im.size[0] >= box[2] and im.size[1] >= box[3]:
                im = im.crop(box)
            im.save(out, quality=90)
        raw.unlink()
        return out

    def _window(s, c, out):
        """what the player sees, buttons and words too. The engine always writes to its Pictures folder, so one after the other"""
        with open(core.SLOTS / "pictures.lock", "w") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            seen = json.loads(c.call("read_output", {"since": 0, "limit": 5000}))["next"]
            c.call("ui_action", {"action": "screenshot"})
            for _ in range(100):
                c.lua("task.wait()", "client")
                rows = json.loads(c.call("read_output", {"since": seen, "contains": "Screenshot"})).get("lines", [])
                for r in rows:
                    m = re.search(r"Screenshot saved to (.+\.png)", r["text"])
                    if m:
                        os.replace(m[1], out)
                        return
        raise Trouble("no picture came")

    def log(s, everything=False):
        """(errors, warnings, prints) since the last call"""
        t = s._do(lambda c: c.call("read_output", {"since": 0 if everything else s.d["seen"], "limit": 5000}))
        d = json.loads(t)
        rows = d.get("lines") or d.get("messages") or d.get("output") or []
        s.d["seen"] = d.get("next", d.get("cursor", s.d["seen"]))
        s._save()
        kind = {"error": "Error", "warn": "Warn"}
        text = "\n".join(f"{kind.get(r.get('level'), 'Info')}: {r.get('text')}" for r in rows if isinstance(r, dict))
        return play.Log(text)

    def save(s, file):
        s._do(lambda c: c.call("save_place", {"file": str(Path(file).resolve())}))

    def open(s, place):
        s._do(lambda c: c.call("open_place", {"file": str(Path(place).resolve()), "discard_changes": True}))
        s.d["place"], s.d["playing"] = str(place), False
        s._save()

    def stop(s):
        core.stop_pid(s.pid)
        if s.w:
            s.w.close()
        if s.d["name"]:
            (WINDOWS / f"{s.d['name']}.json").unlink(missing_ok=True)

    def __enter__(s):
        return s

    def __exit__(s, *a):
        s.stop()


def vec(t):
    return [float(x) for x in t.split(",")]


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    q = p.add_subparsers(dest="do", required=True)
    a = q.add_parser("start")
    a.add_argument("name")
    a.add_argument("place")
    a.add_argument("--device", default="iphone_11")
    a.add_argument("--scale", type=float, default=0.5)
    a.add_argument("--size", default="844x390")
    a.add_argument("--quick", "--no-render", action="store_true")
    a.add_argument("--look", choices=play.LOOKS, default="light")
    a.add_argument("--core-ui", action="store_true")
    a.add_argument("--online", action="store_true")
    a.add_argument("--wait", type=float, default=1200)
    for n in ("play", "edit", "stop"):
        q.add_parser(n).add_argument("name")
    a = q.add_parser("lua")
    a.add_argument("name")
    a.add_argument("file", nargs="?")
    a.add_argument("-e", dest="code")
    a.add_argument("--on", choices=["edit", "client", "server"])
    a = q.add_parser("run")
    a.add_argument("name")
    a.add_argument("seconds", type=float)
    a = q.add_parser("tap")
    a.add_argument("name")
    a.add_argument("what")
    a = q.add_parser("key")
    a.add_argument("name")
    a.add_argument("keys", nargs="+")
    a = q.add_parser("shot")
    a.add_argument("name")
    a.add_argument("out", nargs="?")
    a.add_argument("--at", type=vec)
    a.add_argument("--look", type=vec)
    a.add_argument("--frame")
    a.add_argument("--fov", type=float)
    a = q.add_parser("log")
    a.add_argument("name")
    a.add_argument("--all", action="store_true")
    a = q.add_parser("save")
    a.add_argument("name")
    a.add_argument("file")
    a = q.add_parser("open")
    a.add_argument("name")
    a.add_argument("place")
    q.add_parser("list")
    a = p.parse_args()
    if a.do == "list":
        for f in sorted(WINDOWS.glob("*.json")) if WINDOWS.exists() else []:
            d = json.loads(f.read_text())
            if core.alive(d["pid"]):
                print(f"{d['name']:12} {Path(d['place']).name:24} {'playing' if d['playing'] else 'edit':8} used {int(time.time() - f.stat().st_mtime)} s ago")
            else:
                f.unlink()
        for k in core.LIMIT:
            print(f"{k}: {len(core._users(k))} of {core.LIMIT[k]} engines in use, " + ("; ".join(f"{d['who']}" for d in core._users(k)) or "nobody"))
        print(f"free memory {core.free_mb()} MB")
        return 0
    if a.do == "start":
        f = WINDOWS / f"{a.name}.json"
        if f.exists() and core.alive(json.loads(f.read_text())["pid"]):
            raise Trouble(f"there is already a window '{a.name}': studio.py stop {a.name}, or take another name")
        g = Game(a.place, a.device, a.scale, a.quick, a.name, a.size, online=a.online, wait=a.wait, core_ui=a.core_ui, look=a.look)
        g._save()
        g.w.slot.file.close()  # the engine keeps the seat, this script goes away
        print(f"window '{a.name}' is open ({Path(a.place).name})")
        return 0
    g = Game.find(a.name)
    if a.do == "lua":
        code = a.code if a.code is not None else (sys.stdin.read() if a.file in (None, "-") else Path(a.file).read_text())
        r = g.lua(code, a.on)
        print("\n".join(g.printed))
        if g.back:
            print("->", ", ".join(json.dumps(x) for x in g.back))
    elif a.do == "run":
        g.run(a.seconds)
    elif a.do == "tap":
        print("tapped at %.0f, %.0f" % tuple(g.tap(a.what)))
    elif a.do == "key":
        for k in a.keys:
            n, _, h = k.partition(":")
            g.key(n, float(h or 0))
    elif a.do == "shot":
        print(g.shot(a.out, a.at, a.look, a.frame, a.fov))
    elif a.do == "log":
        l = g.log(a.all)
        for x in l.prints:
            print("  |", x[:400])
        for t, rows in (("ERROR", l.errors), ("warning", l.warnings)):
            for x, n in play.Log.dedupe(rows):
                print(f"{t}{f' x{n}' if n > 1 else ''}: {x[:700]}")
        return 1 if l.errors else 0
    elif a.do == "save":
        g.save(a.file)
    elif a.do == "open":
        g.open(a.place)
    else:
        getattr(g, a.do)()
        print({"play": "playing", "edit": "stopped", "stop": "closed"}[a.do])
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Trouble as e:
        print("ERROR", e)
        sys.exit(2)
