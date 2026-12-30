"""core.py: what all tools of ch1 share: paths, engine processes, slots (never more engines than the machine can carry), the MCP client."""
import base64, fcntl, glob, http.client, json, os, random, signal, socket, subprocess, sys, time
from pathlib import Path

CH1 = Path(__file__).resolve().parents[1]
REPO = CH1.parents[1]


def _scratch():
    p = os.environ.get("HIT_SCRATCH")
    if p:
        return Path(p)
    found = [Path(x).parents[1] for x in glob.glob("/tmp/claude-0/s/*/scratchpad/rig/home")]
    found.sort(key=lambda x: x.stat().st_mtime)
    return found[-1] if found else Path("/tmp/thehit")


SCRATCH = _scratch()
ENGINE = Path(os.environ.get("HIT_ENGINE", "/home/user/rustudio-org/rustudio/target/agent/rustudio"))
HOME = Path(os.environ.get("HIT_ENGINE_HOME", SCRATCH / "rig/home"))  # Studio's own content (fonts, sky, PlayerModule) lies in there
STORE = Path(os.environ.get("HIT_STORE", SCRATCH / "store"))  # our assets: <id>.png .ogg .mesh .rbxm
WORK = Path(os.environ.get("HIT_WORK", SCRATCH / "hit"))  # the unpacked work zip of the private repo
LUAU = Path(os.environ.get("HIT_LUAU", SCRATCH / "luau"))
RUNS = Path(os.environ.get("HIT_RUNS", SCRATCH / "runs"))  # logs, pictures
import signal
if __import__("threading").current_thread() is __import__("threading").main_thread():
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))  # stopped by a clock (timeout): the engine closes too, it does not run on alone and eat the machine
SLOTS = Path(os.environ.get("HIT_SLOTS", SCRATCH / "slots"))
IDS = CH1 / "assets/ids.json"
# Several computers work on this tree. Each one writes only its own table (assets/ids_b.json ...) and has its own numbers, all read all of them
MACHINE = os.environ.get("HIT_MACHINE") or ((SCRATCH / "machine.txt").read_text().strip() if (SCRATCH / "machine.txt").exists() else "")  # "" = the first computer, "b" "c" "d" = the others
IDS_MINE = CH1 / ("assets/ids_%s.json" % MACHINE if MACHINE else "assets/ids.json")
ID_BASE = 990000000000 + {"": 0, "b": 10**9, "c": 2 * 10**9, "d": 3 * 10**9}[MACHINE]

# how many engines may live at the same time, and how much free memory (MB) a new one wants
LIMIT = {"render": int(os.environ.get("HIT_RENDER", 3)), "cheap": int(os.environ.get("HIT_CHEAP", 5)), "build": 3, "heavy": int(os.environ.get("HIT_HEAVY", 4))}  # heavy = Blender, voice models ... (tools/seat.py)
NEED = {"render": int(os.environ.get("HIT_MEMORY", 2000)), "cheap": 1500, "build": 1200, "heavy": 1200}  # measured: a run without pictures never took more than 0.9 GB
GROWS = {"render": 2200, "cheap": 500, "build": 400, "heavy": 1500}  # what an engine takes once it runs, as long as nobody measured it (a young one has not taken it yet)
IDLE = int(os.environ.get("HIT_IDLE", 120))  # a studio window nobody used for so many seconds may be closed when somebody else waits


def _broadcast():  # news of main for everybody: comes with every tool, on the error channel, once per process tree
    f = CH1 / "BROADCAST.txt"
    if f.exists() and f.stat().st_size and not os.environ.get("HIT_TOLD"):
        os.environ["HIT_TOLD"] = "1"
        print(f.read_text().rstrip(), file=sys.stderr)


_broadcast()


class Trouble(Exception):
    """a message for a person, no traceback"""


def say(*a):
    print(*a, file=sys.stderr, flush=True)


LINUX = os.path.exists("/proc/meminfo")  # else a Mac of GitHub: it does one job alone, nobody has to wait for memory


def free_mb():
    if not LINUX:
        return 100000
    for line in open("/proc/meminfo"):
        if line.startswith("MemAvailable"):
            return int(line.split()[1]) // 1024
    return 0


def swap_mb():
    """how much lies in the swap file: the safety net, not a place to live"""
    if not LINUX:
        return 0
    d = {l.split(":")[0]: int(l.split()[1]) for l in open("/proc/meminfo") if l.startswith("Swap")}
    return (d.get("SwapTotal", 0) - d.get("SwapFree", 0)) // 1024


def rss_mb(pid):
    try:
        return int(open(f"/proc/{pid}/statm").read().split()[1]) * 4 // 1024
    except (OSError, IndexError):
        return 0


def spare_mb():
    """free memory, less what the engines that just started will still take"""
    free = free_mb()
    for kind in LIMIT:
        for d in _users(kind):
            if time.time() - d.get("since", 0) < 60:
                free -= max(0, d.get("grows", GROWS[kind]) - rss_mb(d["pid"]))
    return free


def peak(name, mb=None):
    """the most memory (MB) a run of this kind ever took (slots/peak.json), so that the next one waits until so much is free"""
    f = SLOTS / "peak.json"
    d = _info(f)
    if mb:
        d[name] = int(max(mb, d.get(name, 0) * 0.9))  # forgets slowly: places get lighter, too
        t = f.with_suffix(f".{os.getpid()}")
        t.write_text(json.dumps(d, indent=1, sort_keys=True))
        t.replace(f)
    return d.get(name)


def alive(pid):
    if not LINUX:
        return subprocess.run(["ps", "-p", str(pid)], capture_output=True).returncode == 0
    try:
        return open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()[0] != "Z"
    except OSError:
        return False


# ---------------------------------------------------------------- slots
def _info(path):
    try:
        return json.loads(path.read_text() or "{}")
    except (OSError, ValueError):
        return {}


def _users(kind):
    out = []
    for i in range(LIMIT[kind]):
        p = SLOTS / f"{kind}{i}.lock"
        d = _info(p)
        if d and alive(d.get("pid", 0)):
            out.append(d)
    return out


def _reclaim(kind):
    """closes one studio window that nobody used for a while"""
    for d in sorted(_users(kind), key=lambda d: d.get("since", 0)):
        w = d.get("window")
        if not w:
            continue
        f = SLOTS / "windows" / f"{w}.json"
        try:
            idle = time.time() - f.stat().st_mtime
        except OSError:
            idle = 1e9
        if idle > IDLE:
            say(f"[slots] closing the studio window '{w}', nobody used it for {int(idle)} s")
            stop_pid(d["pid"])
            return True
    return False


def _first(q):
    """whose turn is it: the lowest rank, then who came first"""
    best = None
    for t in q.iterdir() if q.exists() else ():
        try:
            since, pid = t.name.split("_")
            if not alive(int(pid)):
                t.unlink(missing_ok=True)
                continue
            key = (0 if time.time() - float(since) > 600 else _info(t).get("rank", 0), float(since))
        except ValueError:
            continue
        if best is None or key < best[0]:
            best = (key, t)
    return best and best[1]


class Slot:
    """one seat for one engine. The lock lives in the open file: the engine inherits it, so it is free again the moment the engine is gone."""

    def __init__(s, kind, who, wait=1200, takes=None, rank=0, job=None):
        """rank 0 goes first, 1 = long runs, 2 = videos go last (who has waited 10 minutes counts as 0). job = what exactly is run: a newer one of the same job takes the place of the older one that still waits"""
        s.kind, s.file, s.grows = kind, None, takes or GROWS[kind]
        need = max(NEED[kind], s.grows + 700)
        q = SLOTS / f"queue_{kind}"
        q.mkdir(parents=True, exist_ok=True)
        ticket = q / f"{time.time():.6f}_{os.getpid()}"
        ticket.write_text(json.dumps({"who": who, "rank": rank, "job": job}))
        if job:
            for t in q.iterdir():
                if t.name < ticket.name and _info(t).get("job") == job:
                    t.unlink(missing_ok=True)
        start = said = time.time()
        try:
            while True:
                if not ticket.exists():
                    raise Trouble("a newer run of the same job stands in the line now, this one is not needed any more")
                first = _first(q)
                if first == ticket or first is None:
                    with open(SLOTS / "start.lock", "w") as one:  # one start after the other, else two see the same free memory
                        fcntl.flock(one, fcntl.LOCK_EX)
                        free = spare_mb()
                        polite = kind == "render" and free < need + 1000 and any(_first(SLOTS / f"queue_{k}") and len(_users(k)) < LIMIT[k] for k in ("cheap", "build"))  # runs without pictures first
                        if free >= need and swap_mb() < 3000 and not polite:
                            for i in range(LIMIT[kind]):
                                f = open(SLOTS / f"{kind}{i}.lock", "a+")
                                try:
                                    fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
                                except BlockingIOError:
                                    f.close()
                                    continue
                                s.file = f
                                s.note(who=who, pid=os.getpid())
                                return
                    if _reclaim(kind) or free < need and any(_reclaim(k) for k in LIMIT):
                        time.sleep(0.5)
                        continue
                now = time.time()
                if now - start > wait:
                    raise Trouble(f"no free engine slot ({kind}) after {int(now - start)} s. In use: " + s.text())
                if now - said > 30:
                    said = now
                    say(f"[slots] waiting {int(now - start)} s for a free engine ({kind}, {need} MB wanted, {free_mb()} MB free{', swap is full' if swap_mb() >= 3000 else ''}). In use: " + s.text())
                time.sleep(0.6 + random.random() * 0.8)
        finally:
            ticket.unlink(missing_ok=True)

    def text(s):
        return "; ".join(f"{d.get('who')} for {int(time.time() - d.get('since', 0))} s" for d in _users(s.kind)) or "nobody (memory is short)"

    def note(s, **d):
        s.file.seek(0)
        s.file.truncate()
        s.file.write(json.dumps(dict(d, since=time.time(), grows=s.grows)))
        s.file.flush()

    def fileno(s):
        return s.file.fileno()

    def close(s):
        if s.file:
            s.file.close()
            s.file = None


# ---------------------------------------------------------------- the engine process
def env(online=False, extra=None):
    if not (HOME / ".local/share/rustudio/studio/content/avatar").exists():  # else: yellow stand-in figure, no camera scripts, every test is worth nothing
        raise Trouble(f"Studio's content is not complete in {HOME}. Repair: HOME={HOME} RUSTUDIO_STUDIO_DOWNLOAD_DIR=<new folder> {ENGINE} --install-studio-content, then put that folder in the place of {HOME}/.local/share/rustudio/studio")
    e = dict(os.environ, HOME=str(HOME), RUSTUDIO_NO_UPDATE_CHECK="1", RUSTUDIO_NO_DIALOG="1", RUSTUDIO_LOCAL_ASSETS=str(STORE), RUST_BACKTRACE="0",
             RUSTUDIO_NO_SESSION="1", RUSTUDIO_NO_KEYRING="1", RUSTUDIO_DETERMINISTIC="1", RUSTUDIO_DATASTORE_MEMORY_ONLY="1", RUSTUDIO_LOWEND="0")
    e.pop("RUSTUDIO_MCP", None)
    # big blocks go back to the system at once: Map_M1 takes 2.4 GB instead of 3.2 (measured)
    for k, v in (("MALLOC_ARENA_MAX", "2"), ("MALLOC_MMAP_THRESHOLD_", "262144"), ("MALLOC_TRIM_THRESHOLD_", "262144"), ("MALLOC_TOP_PAD_", "65536")):
        e.setdefault(k, v)
    if not online:
        e["RUSTUDIO_OFFLINE"] = "1"  # store and cache only: the same result every time, no waiting for the net
    e.update(extra or {})
    return e


def stop_pid(pid, grace=4):
    """ends one of OUR engines"""
    try:
        if LINUX and b"rustudio" not in open(f"/proc/{pid}/cmdline", "rb").read():
            return
        os.kill(pid, signal.SIGCONT)
        os.kill(pid, signal.SIGTERM)
        end = time.time() + grace
        while alive(pid) and time.time() < end:
            time.sleep(0.05)
        if alive(pid):
            os.kill(pid, signal.SIGKILL)
    except (OSError, ProcessLookupError):
        pass


def free_port():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class LuaError(Trouble):
    pass


class Client:
    """talks to an edit window over MCP"""

    def __init__(s, port, timeout=600):
        s.port, s.timeout, s.sid, s.n = port, timeout, None, 1
        s.rpc("initialize", {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "ch1", "version": "1"}})

    def rpc(s, method, params):
        c = http.client.HTTPConnection("127.0.0.1", s.port, timeout=s.timeout)
        h = {"Authorization": "Bearer lab", "Content-Type": "application/json", "Accept": "application/json, text/event-stream"}
        if s.sid:
            h["Mcp-Session-Id"] = s.sid
        s.n += 1
        c.request("POST", "/mcp", json.dumps({"jsonrpc": "2.0", "id": s.n, "method": method, "params": params}), h)
        r = c.getresponse()
        b = r.read().decode()
        s.sid = r.getheader("Mcp-Session-Id") or s.sid
        c.close()
        if not b:
            return None
        if b.startswith(("event", "data")):
            b = [x[6:] for x in b.split("\n") if x.startswith("data: ")][-1]
        return json.loads(b)

    def call(s, tool, args=None, png=None):
        r = s.rpc("tools/call", {"name": tool, "arguments": args or {}})
        if r is None or "error" in r:
            raise Trouble(f"{tool}: {json.dumps((r or {}).get('error'))[:2000]}")
        text = []
        for c in r["result"].get("content", []):
            if c["type"] == "text":
                text.append(c["text"])
            elif c["type"] == "image" and png:
                Path(png).write_bytes(base64.b64decode(c["data"]))
        t = "\n".join(text)
        if r["result"].get("isError"):
            raise (LuaError if tool == "run_luau" else Trouble)(t[:6000])
        return t

    def lua(s, code, target="edit", timeout=600):
        """runs Luau, returns (list of printed lines, list of returned values)"""
        t = s.call("run_luau", {"code": code, "target": target, "timeout": timeout})
        try:
            d = json.loads(t)
        except ValueError:
            return [t], []
        return d.get("output", []), d.get("returned", [])


class Window(Client):
    """an edit window without a screen. kind "cheap" = nothing is drawn (0.3 GB, fast), "render" = pictures work (1.5 GB and more)"""

    def __init__(s, place, kind="cheap", size="844x390", args=(), who="window", wait=1200, online=False, extra=None, name=None, log=None, seat=None):
        if not ENGINE.exists():
            raise Trouble(f"the engine is missing: {ENGINE}")
        s.slot = Slot(seat or kind, who, wait)
        RUNS.mkdir(parents=True, exist_ok=True)
        s.log = Path(log) if log else RUNS / f"window_{os.getpid()}.log"
        for attempt in range(3):
            port = free_port()
            cmd = [str(ENGINE), str(place), "--headless", "--no-ui", "--no-plugins", "--window", size, *(["--no-render"] if kind == "cheap" else []), *args]
            e = env(online, dict({"RUSTUDIO_MCP": str(port), "RUSTUDIO_MCP_TOKEN": "lab"}, **(extra or {})))
            s.proc = subprocess.Popen(cmd, env=e, stdout=open(s.log, "w"), stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, pass_fds=(s.slot.fileno(),), start_new_session=True, cwd=str(RUNS))
            s.slot.note(who=who, pid=s.proc.pid, window=name, port=port)
            end = time.time() + 90
            while time.time() < end and s.proc.poll() is None:
                try:
                    super().__init__(port)
                    return
                except (OSError, http.client.HTTPException, ValueError):
                    time.sleep(0.1)
            stop_pid(s.proc.pid)
        s.slot.close()
        raise Trouble(f"the engine window did not start (exit code {s.proc.poll()}). Log: " + s.log.read_text()[-1500:])

    def close(s):
        stop_pid(s.proc.pid)
        try:
            s.proc.wait(5)
        except subprocess.TimeoutExpired:
            pass
        s.slot.close()

    def __enter__(s):
        return s

    def __exit__(s, *a):
        s.close()


# ---------------------------------------------------------------- the asset table
class Table:
    """assets/ids.json, name -> {id, fake, kind, file, model, mesh, size, ...}. Use `with Table() as t` to change it (one writer at a time)"""

    def __init__(s):
        s.lock = None
        s.load()

    def load(s):
        s.other = {}
        def take(d, more):  # a real Roblox number is never replaced by an invented one
            d.update({k: v for k, v in more.items() if not (v.get("fake") and k in d and not d[k].get("fake"))})
        for f in sorted(IDS.parent.glob("ids*.json"), key=lambda f: (f.name == "ids.json", f.name)):  # the main table comes last: it wins over the helpers
            if f != IDS_MINE:
                take(s.other, json.loads(f.read_text()))
        s.d = dict(s.other)
        take(s.d, json.loads(IDS_MINE.read_text()) if IDS_MINE.exists() else {})

    def __enter__(s):
        SLOTS.mkdir(parents=True, exist_ok=True)
        s.lock = open(SLOTS / "ids.lock", "w")
        fcntl.flock(s.lock, fcntl.LOCK_EX)
        s.load()
        return s

    def __exit__(s, kind, *a):
        if kind is None:
            s.save()
        s.lock.close()

    def save(s):
        IDS_MINE.parent.mkdir(parents=True, exist_ok=True)
        mine = {k: v for k, v in s.d.items() if s.other.get(k) != v}  # what another computer has made stays in its table
        text = "{\n" + ",\n".join(json.dumps(k) + ": " + json.dumps(mine[k], ensure_ascii=False) for k in sorted(mine)) + "\n}\n"
        tmp = IDS_MINE.with_suffix(".tmp")
        tmp.write_text(text)
        tmp.replace(IDS_MINE)

    def new_id(s):
        top = max([v["id"] for v in s.d.values() if v.get("fake") and ID_BASE <= v["id"] < ID_BASE + 10**9] + [ID_BASE])
        return top + 1
