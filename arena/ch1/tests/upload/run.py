#!/usr/bin/env python3
"""run.py [--place FILE.rbxl] [--private REPO_DIR] [--models DIR] [NAME ..]: proves tools/upload.py and the workflows ch1-upload.yml, ch1-meshes.yml of the private repo.

No network, no key, no engine: a small Roblox on 127.0.0.1 answers like the real one (fast, slow, 429, 500, no), a stand-in plays gh. The steps of the workflows run as they are written.
Our tables stay untouched: everything happens on copies in <scratch>/up/test.
  --place    a built place (tools/build.py): the whole way from plan to the last mesh number on it
  --models   .rbxm files called like our models, made by the engine; without them the test writes its own
NAME = only these tests (names of the functions below)
"""
import argparse, base64, email.parser, gzip, hashlib, json, os, re, shutil, stat, struct, subprocess, sys, threading, time, traceback, zipfile
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOOLS = HERE.parents[1] / "tools"
sys.path.insert(0, str(TOOLS))
import core, rbxm, upload
import yaml

W = core.SCRATCH / "up/test"
KEY = "TESTKEY" + hashlib.sha1(b"not a real key").hexdigest()
PRIVATE = Path("/home/user/roblox-test")
PLACE = MODELS = None


# ---------------------------------------------------------------- a small Roblox
class Roblox(ThreadingHTTPServer):
    """rule(name, kind, how many times it was sent) says what happens to a file:
    ok · 429 · 500 · drop (hangs up) · slow (takes long) · never (is never done) · error (breaks while it is worked on) · badname (400, moderated) · bad (400) · reject · review (looked at, then fine) · late (looked at, then no) · counted (500, but it went through) · quota"""
    daemon_threads = True

    def __init__(s, rule=lambda name, kind, n: "ok", owner=upload.OWNER, audio=(82, 100), can=("read", "write"), models=None):
        super().__init__(("127.0.0.1", 0), Answer)
        s.rule, s.owner, s.audio, s.can, s.models = rule, owner, list(audio), can, models or {}
        s.sent, s.ops, s.assets, s.lock, s.now, s.most, s.wrong, s.last = {}, {}, {}, threading.Lock(), 0, 0, [], 70000000000
        threading.Thread(target=s.serve_forever, daemon=True).start()

    @property
    def url(s):
        return f"http://127.0.0.1:{s.server_address[1]}"

    def posts(s):
        return sum(s.sent.values())

    def handle_error(s, *a):
        pass


class Answer(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(s, *a):
        pass

    def say(s, code, d, head=()):
        raw = d if isinstance(d, bytes) else json.dumps(d).encode()
        s.send_response(code)
        for k, v in head:
            s.send_header(k, v)
        s.send_header("Content-Length", str(len(raw)))
        s.end_headers()
        s.wfile.write(raw)

    def do_GET(s):
        r, p = s.server, s.path.split("?")[0]
        if p.startswith("/cdn/"):  # the store behind the signed address: a key does not belong there
            if s.headers.get("x-api-key"):
                r.wrong.append("the key was sent to the file store")
            return s.say(200, gzip.compress(r.models[p[5:]].read_bytes()), [("Content-Encoding", "gzip")])
        if s.headers.get("x-api-key") != KEY:
            return s.say(401, {"message": "Invalid API Key"})
        if p == f"/cloud/v2/users/{upload.OWNER}/asset-quotas":
            return s.say(200, {"assetQuotas": [{"path": f"users/{upload.OWNER}/asset-quotas/1", "quotaType": "RATE_LIMIT_UPLOAD", "assetType": "AUDIO", "usage": str(r.audio[0]), "capacity": str(r.audio[1]), "period": "MONTH", "usageResetTime": "2027-01-11T21:25:00Z"},
                                               {"quotaType": "RATE_LIMIT_CREATOR_STORE_DISTRIBUTE", "assetType": "MODEL", "capacity": "10", "period": "MONTH"}]})
        if m := re.fullmatch(r"/assets/v1/operations/([\w-]+)", p):
            with r.lock:
                o = r.ops.get(m[1])
                if o:
                    o["left"] -= 1
            if not o:
                return s.say(404, {"code": "NOT_FOUND", "message": "no such operation"})
            if o["left"] % 5 == 3:  # sometimes the asking itself fails
                return s.say(503, b"upstream connect error")
            if o["left"] > 0:
                return s.say(200, {"path": "operations/" + m[1]} | ({"done": False} if o["left"] % 2 else {}))  # older answers leave `done` out
            return s.say(200, {"path": "operations/" + m[1], "operationId": m[1], "done": True} | o["end"])
        if m := re.fullmatch(r"/assets/v1/assets/(\d+)", p):
            a = r.assets[int(m[1])]
            a["looks"] += 1
            return s.say(200, {"assetId": m[1], "moderationResult": {"moderationState": a["then"] if a["looks"] > 2 else "Reviewing"}})
        if m := re.fullmatch(r"/asset-delivery-api/v1/assetId/(\d+)", p):
            with r.lock:
                n = r.sent[m[1]] = r.sent.get(m[1], 0) + 1
            what = r.rule(m[1], "download", n)
            if what in ("429", "500"):
                return s.say(int(what), {"message": "Too many requests"}, [("retry-after", "1")] if what == "429" else ())
            if what == "403" or m[1] not in r.models:
                return s.say(403, {"errors": [{"code": 0, "message": "User is not authorized to access Asset."}]})
            return s.say(200, {"location": f"{r.url}/cdn/{m[1]}?sig=SECRETADDRESS", "assetTypeId": 10})
        s.say(404, {})

    def do_POST(s):
        r, body = s.server, s.rfile.read(int(s.headers["Content-Length"]))
        if s.path == "/api-keys/v1/introspect":
            if s.headers.get("x-api-key"):
                r.wrong.append("the key was in the head of introspect")
            if json.loads(body)["apiKey"] != KEY:
                return s.say(400, {"message": "Invalid API key"})
            return s.say(200, {"name": "game", "authorizedUserId": r.owner, "scopes": [{"name": "asset", "operations": list(r.can), "userIds": ["*"]}, {"name": "universe-places", "operations": ["write"]}], "enabled": True, "expired": False})
        if s.path != "/assets/v1/assets" or s.headers.get("x-api-key") != KEY:
            return s.say(401, {"message": "Invalid API Key"})
        with r.lock:
            r.now += 1
            r.most = max(r.most, r.now)
        try:
            s.new_file(r, body)
        finally:
            with r.lock:
                r.now -= 1

    def new_file(s, r, body):
        m = email.parser.BytesParser().parsebytes(b"Content-Type: " + s.headers["Content-Type"].encode() + b"\r\n\r\n" + body)
        part = {p.get_param("name", header="content-disposition"): p for p in m.get_payload()}
        a, f = json.loads(part["request"].get_payload(decode=True)), part["fileContent"]
        data = f.get_payload(decode=True)
        name, kind = a["displayName"], {"Image": "image", "Model": "model", "Audio": "sound"}.get(a["assetType"])
        fine = {"image/png": b"\x89PNG", "image/jpeg": b"\xff\xd8\xff", "audio/ogg": b"OggS", "model/fbx": b"Kaydara FBX"}
        if (a["creationContext"]["creator"] != {"userId": str(upload.OWNER)} or not name or len(name) > 50 or "description" not in a or not f.get_filename()
                or not data.startswith(fine.get(f.get_content_type(), b"nothing")) or upload.sha(data) != Path(f.get_filename()).stem or not f.get_content_type().startswith({"image": "image", "model": "model", "sound": "audio"}[kind])):
            r.wrong.append(f"{name}: broken request {a} {f.get_content_type()} {len(data)}")
            return s.say(400, {"code": "INVALID_ARGUMENT", "message": "broken request"})
        with r.lock:
            n = r.sent[name] = r.sent.get(name, 0) + 1
            what = r.rule(name, kind, n)
            if kind == "sound" and what not in ("429", "500", "drop", "bad", "badname", "quota"):
                r.audio[0] += 1
            r.last += 1
            i, op = r.last, f"op-{r.last}"
        time.sleep(0.01)
        if what == "drop":
            return s.connection.shutdown(2)
        if what in ("429", "quota"):
            return s.say(429, {"code": "RESOURCE_EXHAUSTED", "message": "Too many requests" if what == "429" else "User has used up the monthly upload quota"}, [("retry-after", "2")] if n % 2 else [("x-ratelimit-reset", "3")])
        if what in ("500", "counted"):
            return s.say(500, {"code": "INTERNAL", "message": "Internal error"})
        if what in ("bad", "badname"):
            return s.say(400, {"code": "INVALID_ARGUMENT", "message": "The display name is moderated" if what == "badname" else "The file can not be parsed"})
        look = {"reject": "Rejected", "review": "Reviewing", "late": "Reviewing"}.get(what, "Approved")
        end = {"error": {"code": "INTERNAL", "message": "conversion failed"}} if what == "error" else {"response": {"path": f"assets/{i}", "assetId": str(i), "displayName": name, "assetType": a["assetType"], "moderationResult": {"moderationState": look}}}
        r.ops[op] = {"left": {"slow": 12, "never": 10 ** 9}.get(what, 2), "end": end}
        r.assets[i] = {"name": name, "sha": upload.sha(data), "kind": kind, "looks": 0, "then": "Rejected" if what == "late" else "Approved"}
        s.say(200, {"path": f"operations/{op}", "operationId": op, "done": False} if i % 2 else {"path": f"operations/{op}"})


# ---------------------------------------------------------------- GitHub: runs the steps of a workflow as they are written
GH = """#!/usr/bin/env python3
import os, sys
from pathlib import Path
S, path = Path(os.environ["FAKE_ARTIFACTS"]), sys.argv[2]
if os.environ.get("GH_BROKEN"): sys.exit("HTTP 403: Resource not accessible by integration")
if "artifacts?name=ch1-result" in path: print("\\n".join(f.stem for f in sorted(S.glob("*.zip"), reverse=True)))
else: sys.stdout.buffer.write((S / (path.split("/artifacts/")[1].split("/")[0] + ".zip")).read_bytes())
"""


class Repo:
    """a private repo of our own with the real workflow files in it"""

    def __init__(s, name):
        s.dir = W / name
        shutil.rmtree(s.dir, ignore_errors=True)
        (s.dir / ".github/workflows").mkdir(parents=True)
        for f in ("ch1-upload.yml", "ch1-meshes.yml"):
            shutil.copy(PRIVATE / ".github/workflows" / f, s.dir / ".github/workflows" / f)
        s.art = s.dir.with_name(name + "_artifacts")
        shutil.rmtree(s.art, ignore_errors=True)
        s.art.mkdir()
        s.runs = 0

    def fill(s, files):
        """a small package: {name: kind}"""
        items = []
        (s.dir / "ch1_upload/files").mkdir(parents=True, exist_ok=True)
        for i, (n, kind) in enumerate(files.items()):
            data = {"image": b"\x89PNG", "model": b"Kaydara FBX Binary", "sound": b"OggS"}[kind] + n.encode() * 40
            h, end = upload.sha(data), {"image": ".png", "model": ".fbx", "sound": ".ogg"}[kind]
            (s.dir / "ch1_upload/files" / (h + end)).write_bytes(data)
            items.append({"key": f"{kind}:{h}", "name": n, "names": [n], "kind": kind, "hash": h, "file": h + end, "type": upload.TYPES[end], "display": "TH1_" + n, "bytes": len(data), "old": {n: 990000001000 + i}})
        (s.dir / "ch1_upload/plan.json").write_text(json.dumps({"made": "", "for": "test", "owner": upload.OWNER, "items": items}))
        return s

    def run(s, server, flow="ch1-upload.yml", speed=0.004, more=None, **inputs):
        """(exit code, log, folder with the files of the artifact)"""
        s.runs += 1
        y = yaml.safe_load((s.dir / ".github/workflows" / flow).read_text())
        job = next(iter(y["jobs"].values()))
        given = {k: str(v.get("default", "")).lower() if v.get("type") == "boolean" else str(v.get("default", "")) for k, v in y[True]["workflow_dispatch"]["inputs"].items()}
        given.update({k: str(v) for k, v in inputs.items()})
        box = s.dir.with_name(f"{s.dir.name}_run{s.runs}")
        shutil.rmtree(box, ignore_errors=True)
        box.mkdir()
        shutil.copytree(s.dir / "ch1_upload", box / "ch1_upload")  # what the sparse checkout brings
        (box / "bin").mkdir()
        (box / "bin/gh").write_text(GH)
        (box / "bin/gh").chmod(0o755)
        code, log = 0, ""
        for step in job["steps"]:
            if "run" in step and not code:
                def value(v):
                    v = re.sub(r"\$\{\{ github\.event\.inputs\.(\w+) \}\}", lambda m: given[m[1]], str(v))
                    return v.replace("${{ secrets.ROBLOX_API_KEY }}", KEY).replace("${{ secrets.ROBLOX_KEY_PLACE }}", KEY).replace("${{ github.token }}", "ghtoken")
                env = {"PATH": f"{box / 'bin'}:{os.environ['PATH']}", "HOME": str(box), "GITHUB_REPOSITORY": "x/y", "GITHUB_RUN_ID": str(s.runs), "FAKE_ARTIFACTS": str(s.art), "ROBLOX_API": server.url, "ROBLOX_SPEED": str(speed), "NO_PROXY": "127.0.0.1", "PYTHONUNBUFFERED": "1"}
                env.update({k: value(v) for k, v in (step.get("env") or {}).items()} | (more or {}))
                assert "${{" not in json.dumps(env), env
                (box / "step.sh").write_text(step["run"])
                r = subprocess.run(["bash", "-e", str(box / "step.sh")], cwd=box, env=env, capture_output=True, text=True, timeout=1500)
                code, log = r.returncode, log + r.stdout + r.stderr
        keep = job["steps"][-1]
        assert keep["uses"].startswith("actions/upload-artifact") and keep["if"] == "always()"
        made = box / keep["with"]["path"]
        if made.is_file():
            with zipfile.ZipFile(s.art / f"{9000 + s.runs}.zip", "w") as z:
                z.write(made, made.name)
        assert KEY not in log and "SECRETADDRESS" not in log, "the key or a signed address stands in the log"
        assert not made.is_file() or KEY not in made.read_text()
        assert not server.wrong, server.wrong
        return code, log, made


def states(made):
    out = {}
    for x in json.loads(made.read_text())["items"].values():
        out.setdefault(x["state"], []).append(x["name"])
    return {k: sorted(v) for k, v in out.items()}


# ---------------------------------------------------------------- the workflow for uploads
def workflow_is_careful():
    for f in ("ch1-upload.yml", "ch1-meshes.yml"):
        t = (PRIVATE / ".github/workflows" / f).read_text()
        y = yaml.safe_load(t)
        assert list(y[True]) == ["workflow_dispatch"], "it may only be started by hand"
        assert "TEMP_KEY" not in t and set(re.findall(r"secrets\.(\w+)", t)) == {{"ch1-upload.yml": "ROBLOX_API_KEY", "ch1-meshes.yml": "ROBLOX_KEY_PLACE"}[f]}
        assert all(v == "read" for v in y["permissions"].values())
    assert yaml.safe_load((PRIVATE / ".github/workflows/ch1-upload.yml").read_text())[True]["workflow_dispatch"]["inputs"]["dry"]["default"] is True


def names_are_judged_the_same_on_both_sides():
    bad = "Blood_C NpcDeath1 KILLSHOT Painkiller HurtFlash Corpse DeadMan GoreA Gory PleaHelp Groans T_wounded Screams npc_pain_02".split()
    good = "PaintCan T_SQ_Painting ShopAInside LookIllum Skillet PleatedSkirt Deadbolt PleaseWait OpenSpace HitMoves SpareTyre FxDust V_MARCO Woodland".split()
    t = (PRIVATE / ".github/workflows/ch1-upload.yml").read_text()
    line = re.search(r"^ +(BAD, FINE = .*?)(?:  #.*)?$", t, re.M)[1]
    rule = re.search(r"if any\((BAD\.search.*?), \" \"\.join", t)[1]
    space = {"re": re}
    exec(line, space)
    theirs = lambda n: any(space["BAD"].search(space["FINE"].sub(" ", w.lower())) for w in re.findall(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+", n))
    assert "FINE.sub" in rule
    for n in bad:
        assert upload.bad_word(n) and theirs(n), n
    for n in good:
        assert not upload.bad_word(n) and not theirs(n), n


def every_kind_of_answer():
    odd = {"TH1_P1": lambda n: "429" if n < 3 else "ok", "TH1_P2": lambda n: "500" if n < 3 else "ok", "TH1_P3": lambda n: "drop" if n < 2 else "ok", "TH1_P4": lambda n: "slow", "TH1_P5": lambda n: "reject",
           "TH1_P6": lambda n: "error" if n < 2 else "ok", "TH1_P7": lambda n: "500", "TH1_P8": lambda n: "bad", "TH1_P9": lambda n: "review", "TH1_P10": lambda n: "late", "TH1_M1": lambda n: "429" if n < 2 else "slow"}
    r = Roblox(lambda name, kind, n: odd.get(name, lambda n: "ok")(n))
    repo = Repo("answers").fill({**{f"P{i}": "image" for i in range(40)}, **{f"M{i}": "model" for i in range(10)}, "S1": "sound", "S2": "sound"})
    code, log, made = repo.run(r, dry="false")
    s = states(made)
    assert s["failed"] == ["P7", "P8"] and s["refused"] == ["P10", "P5"] and len(s["up"]) == 48 and set(s) == {"up", "failed", "refused"}, s
    assert code == 1, "a run with failed files has to be red"
    assert r.sent["TH1_P7"] == 3 and r.sent["TH1_P8"] == 1 and r.sent["TH1_P5"] == 1 and r.sent["TH1_P6"] == 2 and r.sent["TH1_P2"] == 3, r.sent
    assert 2 <= r.most <= 6, f"{r.most} at once"
    d = json.loads(made.read_text())
    for x in d["items"].values():
        if x["state"] == "up":
            a = r.assets[x["id"]]
            assert a["name"] == x["display"] and a["sha"] == x["hash"] and x["review"] == "Approved", x
            assert re.search(rf"^UPLOADED {x['name']} {x['kind']} {x['id']}$", log, re.M), x["name"]
    assert "KEY owner 7192261501" in log and "QUOTA AUDIO RATELIMITUPLOAD: 82 of 100 per MONTH" in log and "SOUNDS LEFT 18" in log
    assert d["quota"]["AUDIO"]["used"] == 84 and d["owner"] == upload.OWNER and d["stopped"] is None
    # the next run: nothing twice, only the failed ones again
    before = dict(r.sent)
    code, log, made = repo.run(r, dry="false")
    again = {n for n in r.sent if r.sent[n] != before.get(n)}
    assert again == {"TH1_P7", "TH1_P8"}, again
    assert len(states(made)["up"]) == 48, "a result holds everything that went up in earlier runs too"
    return f"{sum(before.values())} posts for 52 files, at most {r.most} at once"


def only_the_owners_key():
    r = Roblox(owner=25192607)
    code, log, made = Repo("owner").fill({"A": "image"}).run(r, dry="false")
    assert code == 1 and r.posts() == 0 and "nothing goes up" in log and not made.exists()
    r = Roblox(can=("read",))
    code, log, made = Repo("scope").fill({"A": "image"}).run(r, dry="false")
    assert code == 1 and r.posts() == 0


def looking_uploads_nothing():
    r = Roblox()
    code, log, made = Repo("dry").fill({"A": "image", "B": "sound", "BloodyC": "image"}).run(r)  # dry is what happens without a word
    assert code == 0 and r.posts() == 0 and not made.exists()
    assert "WOULD UPLOAD A image" in log and "WOULD UPLOAD BloodyC" not in log and "may not go up" in log, log


def limit_and_kinds():
    r, repo = Roblox(), Repo("limit").fill({**{f"P{i}": "image" for i in range(9)}, "M1": "model", "S1": "sound"})
    code, log, made = repo.run(r, dry="false", kinds="image", limit=3)
    assert code == 0 and len(states(made)["up"]) == 3 and r.posts() == 3, log
    code, log, made = repo.run(r, dry="false", kinds="image, model")
    assert code == 0 and len(states(made)["up"]) == 10 and r.posts() == 10 and "S1" not in str(states(made))
    code, log, made = repo.run(r, dry="false")
    assert code == 0 and states(made)["up"][-1] == "S1" and r.posts() == 11


def stops_after_20_fails():
    r = Roblox(lambda name, kind, n: "bad")
    code, log, made = Repo("fails").fill({f"P{i:02}": "image" for i in range(60)}).run(r, dry="false")
    assert code == 1 and 20 <= r.posts() <= 27 and "20 uploads in a row failed" in log and json.loads(made.read_text())["stopped"], r.posts()
    r = Roblox(lambda name, kind, n: "bad" if int(name[-2:]) % 10 else "ok")  # 9 of 10 fail, never 20 in a row
    code, log, made = Repo("fails2").fill({f"P{i:02}": "image" for i in range(60)}).run(r, dry="false")
    assert r.posts() == 60 and json.loads(made.read_text())["stopped"] is None


def stops_after_the_third_no():
    for rule in ("reject", "badname", "late"):
        r = Roblox(lambda name, kind, n: rule if int(name[-3:]) < 3 else "ok")
        code, log, made = Repo("no_" + rule).fill({f"P{i:03}": "image" for i in range(120)}).run(r, dry="false")
        d = json.loads(made.read_text())
        assert code == 1 and "said no 3 times" in log and d["stopped"] and len(states(made)["refused"]) == 3, (rule, log[-900:])
        assert r.posts() < (100 if rule == "late" else 60), (rule, r.posts())  # late: it asks again after every 25 files
    r = Roblox(lambda name, kind, n: "reject" if int(name[-3:]) < 2 else "ok")
    code, log, made = Repo("no_two").fill({f"P{i:03}": "image" for i in range(40)}).run(r, dry="false")
    assert r.posts() == 40 and json.loads(made.read_text())["stopped"] is None


def sounds_are_counted():
    r, repo = Roblox(audio=(97, 100)), Repo("sounds").fill({**{f"S{i}": "sound" for i in range(6)}, "P1": "image"})
    code, log, made = repo.run(r, dry="false")
    assert len(states(made)["up"]) == 4 and r.audio[0] == 100 and "no free sound uploads left" in log, log
    # Roblox hangs up on a sound although it took it: never send it again by itself
    r = Roblox(lambda name, kind, n: "counted" if name == "TH1_S1" else "ok")
    code, log, made = Repo("counted").fill({"S0": "sound", "S1": "sound", "S2": "sound"}).run(r, dry="false")
    assert r.sent["TH1_S1"] == 1 and "look at the sounds of the account" in log and states(made)["up"] == ["S0", "S2"], log
    # a real failure is sent again
    r = Roblox(lambda name, kind, n: "500" if n < 3 else "ok")
    code, log, made = Repo("again").fill({"S0": "sound"}).run(r, dry="false")
    assert r.sent["TH1_S0"] == 3 and code == 0 and r.audio[0] == 83
    # the quota is gone although nobody told us before: no more sounds, the pictures go on
    r = Roblox(lambda name, kind, n: "quota" if kind == "sound" else "ok")
    code, log, made = Repo("gone").fill({**{f"S{i}": "sound" for i in range(8)}, **{f"P{i}": "image" for i in range(8)}}).run(r, dry="false")
    assert len(states(made)["up"]) == 8 and "NO MORE sounds" in log and sum(v for k, v in r.sent.items() if "S" in k[4:]) == 1, r.sent


def half_finished_goes_on():
    slow = {"on": True}
    r, repo = Roblox(lambda name, kind, n: "never" if name == "TH1_P1" and slow["on"] else "ok"), Repo("half").fill({"P1": "image", "P2": "image", "S1": "sound"})
    code, log, made = repo.run(r, dry="false", speed=0.001)
    assert code == 1 and states(made)["open"] == ["P1"], states(made)
    for o in r.ops.values():
        o["left"] = min(o["left"], 2)  # now Roblox is ready with it
    code, log, made = repo.run(r, dry="false")
    assert code == 0 and r.sent["TH1_P1"] == 1 and len(states(made)["up"]) == 3, "it has to ask for the old number, not send the file again"


def cancelled_run_keeps_its_numbers():
    """somebody stops the run in the middle: what is known is in result.json, the next run sends nothing twice"""
    r, repo = Roblox(lambda name, kind, n: "slow"), Repo("cancel").fill({f"P{i:02}": "image" for i in range(90)})
    box = {}
    t = threading.Thread(target=lambda: box.update(zip(("code", "log", "made"), repo.run(r, dry="false", speed=0.03))))
    t.start()
    here, me, end = str(W / "cancel_run1"), None, time.time() + 90
    while (r.posts() < 14 or not me) and time.time() < end:
        if not me and r.posts():
            for f in Path("/proc").glob("[0-9]*"):
                try:
                    if os.readlink(f / "cwd") == here and (f / "comm").read_text().startswith("python"):
                        me = int(f.name)
                except OSError:
                    pass
        time.sleep(0.02)
    assert me, "the step has to be python itself (exec), else GitHub's stop does not reach it"
    os.kill(me, 2)
    t.join(60)
    sent = r.posts()
    assert box["code"] != 0 and sent < 90, (box["code"], sent)
    d = json.loads(box["made"].read_text())
    assert d["stopped"] and len(d["items"]) >= sent - 1, (len(d["items"]), sent)
    code, log, made = repo.run(r, dry="false")
    assert r.posts() == 90 and len(states(made)["up"]) == 90, f"{r.posts()} posts for 90 files"
    return f"stopped after {sent} of 90"


def stops_when_it_can_not_see_the_past():
    r = Roblox()
    code, log, made = Repo("blind").fill({"A": "image"}).run(r, dry="false", more={"GH_BROKEN": "1"})
    assert code != 0 and r.posts() == 0


# ---------------------------------------------------------------- the workflow for the mesh numbers
def write_model(file, parts, old=False, scale=100.0):
    """a small .rbxm: Model > Model > MeshParts. parts = {name: (number, size)}. old = the way files were written some years ago (MeshId as a word)"""
    word = lambda t: struct.pack("<I", len(t)) + t.encode()
    turn = lambda a: bytes(x[i] for i in range(4) for x in a)
    whole = lambda l: turn([struct.pack(">I", (v << 1 ^ v >> 31) & 0xFFFFFFFF) for v in l])
    steps = lambda l: whole([b - a for a, b in zip([0] + l, l)])

    def real(l):
        out = []
        for v in l:
            u = struct.unpack(">I", struct.pack(">f", v))[0]
            out.append(struct.pack(">I", (u << 1 | u >> 31) & 0xFFFFFFFF))
        return turn(out)
    n, names, chunks = len(parts), list(parts), []
    ids = list(range(2, 2 + n))
    chunks.append((b"INST", struct.pack("<I", 0) + word("Model") + b"\0" + struct.pack("<I", 2) + steps([0, 1])))
    chunks.append((b"INST", struct.pack("<I", 1) + word("MeshPart") + b"\0" + struct.pack("<I", n) + steps(ids)))
    chunks.append((b"PROP", struct.pack("<I", 0) + word("Name") + b"\1" + word("TH1_x") + word("Root")))
    chunks.append((b"PROP", struct.pack("<I", 1) + word("Name") + b"\1" + b"".join(map(word, names))))
    urls = [f"rbxassetid://{parts[k][0]}" for k in names]
    if old:
        chunks.append((b"PROP", struct.pack("<I", 1) + word("MeshId") + b"\1" + b"".join(map(word, urls))))
    else:
        chunks.append((b"PROP", struct.pack("<I", 1) + word("MeshContent") + b"\x22" + whole([1] * n) + struct.pack("<I", n) + b"".join(map(word, urls)) + struct.pack("<II", 0, 0)))
    for k in ("size", "InitialSize"):
        chunks.append((b"PROP", struct.pack("<I", 1) + word(k) + b"\x0e" + b"".join(real([parts[m][1][i] * scale for m in names]) for i in range(3))))
    chunks.append((b"PRNT", b"\0" + struct.pack("<I", n + 2) + steps(ids + [1, 0]) + steps([1] * n + [0, -1])))
    chunks.append((b"END\0", b"</roblox>"))
    Path(file).write_bytes(b"<roblox!\x89\xff\r\n\x1a\n\0\0" + struct.pack("<ii", 2, n + 2) + bytes(8) + b"".join(k + struct.pack("<III", 0, len(b), 0) + b for k, b in chunks))


def reader_understands_all_forms():
    parts = {"Body": (123456789012345, (1, 2, 3)), "Glass B": (99, (0.5, 0, 48.25))}
    for old in (False, True):
        write_model(W / "x.rbxm", parts, old)
        f = rbxm.File(W / "x.rbxm")
        assert list(f.values("MeshPart", "Name").values()) == ["Body", "Glass B"]
        assert list(f.values("MeshPart", "MeshContent", "MeshId").values()) == ["rbxassetid://123456789012345", "rbxassetid://99"]
        assert [tuple(round(v, 3) for v in x) for x in f.values("MeshPart", "size").values()] == [(100, 200, 300), (50, 0, 4825)]
        assert f.up == {2: 1, 3: 1, 1: 0, 0: -1}, f.up
    raw = (W / "x.rbxm").read_bytes()
    for broken in (raw[:200], b"<roblox xmlns=", b"\0" * 50, raw[:-30]):
        (W / "y.rbxm").write_bytes(broken)
        try:
            rbxm.File(W / "y.rbxm")
            assert False, "a broken file has to be told"
        except ValueError:
            pass
    big = PRIVATE / "places/TheHorizonLobby.rbxl"  # saved by Roblox itself, zstd
    if big.exists():
        f = rbxm.File(big)
        m = f.values("MeshPart", "MeshContent", "MeshId")
        assert len(m) == len(f.values("MeshPart", "Name")) > 400 and all(re.fullmatch(r"rbxassetid://\d+", v) for v in m.values())
        return f"{len(m)} meshes in a place that Roblox saved"


def meshes_are_downloaded():
    models = {}
    for i in ("501", "502", "503", "504"):
        models[i] = W / f"m{i}.rbxm"
        write_model(models[i], {"Body": (int(i) * 1000, (1, 2, 3))})
    r = Roblox(lambda i, kind, n: {"501": "429" if n < 3 else "ok", "502": "500" if n < 3 else "ok", "505": "403"}.get(i, "ok"), models=models)
    repo = Repo("down")
    (repo.dir / "ch1_upload").mkdir()
    (repo.dir / "ch1_upload/models.json").write_text(json.dumps({i: ["X" + i] for i in ("501", "502", "503", "504", "505")}))
    code, log, made = repo.run(r, "ch1-meshes.yml")
    assert code == 1 and "GOT 4 of 5" in log and "MISSING 505 HTTP 403" in log and "not authorized" in log, log
    assert sorted(f.name for f in made.iterdir()) == ["501.rbxm", "502.rbxm", "503.rbxm", "504.rbxm", "missing.json"]
    assert (made / "501.rbxm").read_bytes() == models["501"].read_bytes()
    code, log, made = repo.run(r, "ch1-meshes.yml", ids="503 504")
    assert code == 0 and "GOT 2 of 2" in log


# ---------------------------------------------------------------- the tool on its own
def small_world(name):
    """a folder with tables, sources and a private repo of its own"""
    d = W / name
    shutil.rmtree(d, ignore_errors=True)
    (d / "src").mkdir(parents=True)
    (d / "tables").mkdir()
    core.IDS, core.IDS_MINE = d / "tables/ids.json", d / "tables/ids.json"
    upload._seen.clear()
    return d, Repo(name + "_repo").dir


def picture(f, size=64, color=0, end="PNG"):
    from PIL import Image
    Image.new("RGB", (size, size), (color % 256, 90, 200)).save(f, end)
    return f


def entry(kind, i, f, **more):
    return dict({"id": i, "fake": True, "kind": kind, "file": str(f), "model": None, "mesh": None}, **more)


def rules_of_the_plan():
    d, repo = small_world("rules")
    s, t = d / "src", {}
    pic = lambda n, i, side=64, **k: t.update({n: entry("image", i, picture(s / f"{n}.png", side, 10 * len(t)), **({"size": [side, side]} | k))})
    base = 993900000000
    pic("Fine", base + 1), pic("TooBig", base + 2, 1100), pic("BigButKnown", base + 3, 1100), pic("Other", base + 4, size=[32, 32]), pic("BloodPool", base + 5), pic("PaintCan", base + 6)
    t["TooBig"].pop("size")
    pic("Cut", base + 7), pic("Gone", base + 8), pic("Refused", base + 9), pic("IsUp", base + 10), pic("Icon_Listed", base + 11)
    (s / "Cut.png").write_bytes((s / "Cut.png").read_bytes()[:90])
    (s / "Gone.png").unlink()
    shutil.copy(s / "Fine.png", s / "Twin.png")
    t["Twin"] = entry("image", base + 12, s / "Twin.png", size=[64, 64])
    pic("Photo", base + 13)
    picture(s / "Photo.png", 64, 255, "JPEG")  # a jpg that is called png
    pic("Changed", 80000000001)
    t["Changed"]["fake"] = False
    pic("Same", 80000000002)
    t["Same"]["fake"] = False
    (s / "npc_pain").mkdir()
    t["Harmless"] = entry("image", base + 14, picture(s / "npc_pain/a.png"), size=[64, 64])
    for n, i, secs, extra in (("Long", 20, 421, []), ("HitOk", 21, 2, []), ("HitIdle", 22, 2, []), ("Hz", 23, 1, ["-ar", "96000"])):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"sine=frequency={200 + i}:duration={secs}:sample_rate=8000", *extra, "-c:a", "libvorbis" if not extra else "flac", *(["-f", "ogg"] if extra else []), str(s / f"{n}.ogg")], check=True)
        t[n] = entry("sound", base + i, s / f"{n}.ogg", size=secs)
    t["Animation"] = entry("animation", base + 30, s / "x")
    t["Kit/1"] = entry("mesh", base + 31, s / "x")
    core.IDS.write_text(upload.rows(t) + "\n")
    known = upload.Done(repo)
    known.refused[upload.sha((s / "Refused.png").read_bytes())] = {"kind": "image", "names": ["Refused"], "why": "moderation", "id": 5}
    known.done[upload.sha((s / "IsUp.png").read_bytes())] = {"id": 6, "kind": "image", "names": ["Old"], "review": "Approved"}
    known.done["0" * 24] = {"id": 80000000001, "kind": "image", "names": ["Changed"], "review": "Approved"}
    known.done[upload.sha((s / "Same.png").read_bytes())] = {"id": 80000000002, "kind": "image", "names": ["Same"], "review": "Approved"}
    known.quota["AUDIO"] = {"used": 84, "of": 100}
    known.save()
    real = upload.used
    upload.used = lambda places, table: ({n: {"list SoundIds"} if n == "HitIdle" else {"MeshPart.TextureContent"} for n in table}, {"990000009999"})
    try:
        items = upload.plan(["test.rbxl"], repo, d / "package")
    finally:
        upload.used = real
    p = json.loads((d / "package/plan.json").read_text())
    up = {n for x in items for n in x["names"]}
    assert up == {"Fine", "Twin", "BigButKnown", "PaintCan", "Photo", "Changed", "HitOk", "Icon_Listed"}, up
    no = {"TooBig": "1100x1100", "Other": "the table says 32x32", "BloodPool": "blood", "Cut": "can not be read", "Gone": "missing source file", "Refused": "said no", "Long": "421 s", "Hz": "48000 Hz", "Harmless": "pain", "Kit/1": "mesh on its own", "Animation": "animation on its own"}
    assert set(p["refused"]) == set(no), set(p["refused"]) ^ set(no)
    for n, why in no.items():
        assert why in p["refused"][n], (n, p["refused"][n])
    x = {x["name"]: x for x in items}
    assert x["Fine"]["names"] == ["Fine", "Twin"] and x["Photo"]["type"] == "image/jpeg" and x["Photo"]["file"].endswith(".jpg") and x["Fine"]["display"] == "TH1_Fine"
    assert {f.name for f in (d / "package").iterdir()} == {q["file"] for q in items} | {"plan.json", "look_1.jpg"}
    assert all(upload.sha((d / "package" / q["file"]).read_bytes()) == q["hash"] for q in items)
    upload.pack(repo, d / "package")
    q = json.loads((repo / "ch1_upload/plan.json").read_text())
    assert len(q["items"]) == len(items) == len(list((repo / "ch1_upload/files").iterdir()))
    known.done[x["Fine"]["hash"]] = {"id": 7, "kind": "image", "names": ["Fine"], "review": None}
    known.save()
    upload.pack(repo, d / "package")  # what is up in the meantime is taken out
    assert not (repo / "ch1_upload/files" / x["Fine"]["file"]).exists() and len(list((repo / "ch1_upload/files").iterdir())) == len(items) - 1
    for wrong in (d, W):
        try:
            upload.pack(wrong, d / "package")
            assert False, "only the private repo may get the package"
        except core.Trouble:
            pass


def numbers_come_back():
    """take: names, tables of two computers, content that changed, content that was refused later"""
    d, repo = small_world("back")
    s, T = d / "src", d / "tables"
    core.IDS_MINE = T / "ids.json"
    mine = {n: entry("image", 990900000000 + i, picture(s / f"{n}.png", 64, i), size=[64, 64], sha="keepme") for i, n in enumerate(("A", "B", "C", "D"))}
    his = {"E": entry("image", 991900000000, picture(s / "E.png", 64, 77), size=[64, 64]), "Twin": entry("image", 991900000001, picture(s / "Twin.png", 64, 0), size=[64, 64])}
    (T / "ids.json").write_text(upload.rows(mine) + "\n")
    (T / "ids_b.json").write_text(upload.rows(his) + "\n")
    row = lambda n, state, i=None, **k: dict({"key": "image:" + upload.sha((s / f"{n}.png").read_bytes()), "name": n, "names": [n], "kind": "image", "hash": upload.sha((s / f"{n}.png").read_bytes()), "old": {n: (mine | his)[n]["id"]}, "state": state, "id": i, "review": "Approved", "why": None}, **k)
    result = lambda *l: (d / "result.json").write_text(json.dumps({"owner": upload.OWNER, "items": {x["key"]: x for x in l}, "quota": {"AUDIO": {"used": 83, "of": 100}}}))
    result(row("A", "up", 111), row("B", "refused", 112, why="moderation"), row("C", "open"), row("D", "up", 114, review="Reviewing"), row("E", "up", 115))
    picture(s / "D.png", 64, 200)  # painted anew while the old one went up
    upload.take([d / "result.json"], repo)
    a, b = json.loads((T / "ids.json").read_text()), json.loads((T / "ids_b.json").read_text())
    assert a["A"]["id"] == 111 and a["A"]["fake"] is False and a["A"]["was"] == 990900000000 and a["A"]["sha"] == "keepme" and a["A"]["file"] == mine["A"]["file"]
    assert a["B"] == mine["B"] and a["C"] == mine["C"] and a["D"] == mine["D"], "refused, unfinished and changed ones stay made up"
    assert b["E"]["id"] == 115 and b["E"]["was"] == 991900000000 and b["Twin"]["id"] == 111 and set(a) == {"A", "B", "C", "D"} and set(b) == {"E", "Twin"}, "every name stays in its own table"
    k = upload.Done(repo)
    assert k.numbers == {"990900000000": 111, "990900000003": 114, "991900000000": 115, "991900000001": 111} and k.quota["AUDIO"]["used"] == 83 and len(k.refused) == 1, k.numbers
    before = [(T / f).read_text() for f in ("ids.json", "ids_b.json")] + [k.file.read_text()]
    upload._seen.clear()
    upload.take([d / "result.json"], repo)
    upload.take([], repo)
    assert before == [(T / f).read_text() for f in ("ids.json", "ids_b.json")] + [k.file.read_text()], "a second time changes nothing"
    # A gets new content through assets.py add (which keeps the number): it goes up again and gets a new one
    picture(s / "A.png", 64, 123)
    upload._seen.clear()
    result(row("A", "up", 211))
    upload.take([d / "result.json"], repo)
    a = json.loads((T / "ids.json").read_text())
    assert a["A"]["id"] == 211 and a["A"]["was"] == 990900000000 and upload.Done(repo).numbers["990900000000"] == 211
    # somebody at Roblox says no to E a day later
    result(row("E", "refused", 115, why="moderation", review="Rejected"))
    upload.take([d / "result.json"], repo)
    b = json.loads((T / "ids_b.json").read_text())
    assert b["E"]["id"] == 991900000000 and b["E"]["fake"] is True
    # results of another account are never taken
    (d / "result.json").write_text(json.dumps({"owner": 25192607, "items": {}}))
    try:
        upload.take([d / "result.json"], repo)
        assert False
    except core.Trouble:
        pass
    # the artifact got lost: the log of the run is enough
    (repo / "ch1_upload/plan.json").write_text(json.dumps({"items": [row("C", "up")]}))
    (d / "log.txt").write_text("2026-12-28T22:00:00Z UPLOADED C image 113\n2026-12-28T22:00:00Z RESULT 1 up\n")
    upload.take([d / "log.txt"], repo)
    assert json.loads((T / "ids.json").read_text())["C"]["id"] == 113


def mesh_numbers_come_back():
    d, repo = small_world("mesh")
    t = {}
    for i, (n, ms) in enumerate({"Car": {"Body": (6, 5, 16), "Glass": (5, 2, 0)}, "Mug": {"Mug": (0.3, 0.4, 0.3)}, "Hut": {"Wall": (28, 10, 1), "Door": (3, 7, 0.2)}, "Odd": {"X": (1, 2, 3)}, "Waits": {"X": (1, 1, 1)}, "Lost": {"A": (1, 1, 1), "B": (2, 1, 1)}}.items()):
        t[n] = entry("model", 800 + i, d / "none.fbx", meshes=list(ms), fake=False)
        for k, (m, size) in enumerate(ms.items()):
            t[f"{n}/{m}"] = entry("mesh", 990900000100 + 10 * i + k, d / "none.fbx", model=800 + i, mesh=m, size=list(size), at=[0, 0, 0])
    core.IDS.write_text(upload.rows(t) + "\n")
    get = d / "get"
    get.mkdir()
    write_model(get / "800.rbxm", {"Body": (9001, (6, 5, 16)), "Glass": (9002, (5, 2, 0.001))})
    write_model(get / "801.rbxm", {"Mug_1": (9003, (0.3, 0.4, 0.3))}, old=True, scale=1)  # one mesh here, one there: its name does not matter
    write_model(get / "802.rbxm", {"Wall": (9004, (28, 10, 1)), "Door": (9005, (3, 7, 0.2))}, scale=2048 / 28)
    write_model(get / "803.rbxm", {"X": (9006, (3, 2, 1))})  # turned: another shape
    write_model(get / "805.rbxm", {"A": (9007, (1, 1, 1))}, scale=0.01)
    (get / "9.rbxm").write_bytes(b"no")
    upload.meshes(get, repo)
    n = json.loads(core.IDS.read_text())
    ids = {k: (e["id"], e["fake"], e.get("was")) for k, e in n.items() if e["kind"] == "mesh"}
    assert ids["Car/Body"] == (9001, False, 990900000100) and ids["Car/Glass"][0] == 9002 and ids["Mug/Mug"][0] == 9003 and ids["Hut/Door"] == (9005, False, 990900000121) and ids["Lost/A"][0] == 9007
    assert ids["Odd/X"][1] and ids["Waits/X"][1] and ids["Lost/B"][1], ids
    assert set(json.loads((repo / "ch1_upload/models.json").read_text())) == {"803", "804", "805"}
    before = core.IDS.read_text()
    upload.meshes(get, repo)
    assert before == core.IDS.read_text()
    upload.meshes(get, repo, force=True)
    assert json.loads(core.IDS.read_text())["Odd/X"]["id"] == 9006
    known = upload.Done(repo)
    assert known.meshes["800"] == {"Body": 9001, "Glass": 9002} and known.numbers["990900000100"] == 9001
    # the same file under a second name needs no upload and no download
    f = d / "src/car.fbx"
    f.write_bytes(b"Kaydara FBX Binary car")
    known.done[upload.sha(f.read_bytes())] = {"id": 800, "kind": "model", "names": ["Car"], "review": None}
    known.save()
    t = json.loads(core.IDS.read_text())
    t["Car2"] = entry("model", 990900000900, f, meshes=["Body"])
    t["Car2/Body"] = entry("mesh", 990900000901, f, mesh="Body", size=[6, 5, 16], at=[0, 0, 0])
    core.IDS.write_text(upload.rows(t) + "\n")
    upload.take([], repo)
    t = json.loads(core.IDS.read_text())
    assert t["Car2"]["id"] == 800 and t["Car2/Body"]["id"] == 9001 and t["Car2/Body"]["was"] == 990900000901 and t["Car/Body"]["id"] == 9001


# ---------------------------------------------------------------- the whole way on a real place
def cli(*a):
    r = subprocess.run([sys.executable, str(TOOLS / "upload.py"), *map(str, a)], capture_output=True, text=True)
    assert r.returncode == 0, r.stdout[-1500:] + r.stderr[-1500:]
    return r.stdout


def the_whole_way():
    if not PLACE:
        return "left out, no --place"
    d = W / "way"
    shutil.rmtree(d, ignore_errors=True)
    (d / "tables").mkdir(parents=True)
    for f in (TOOLS.parent / "assets").glob("ids*.json"):
        shutil.copy(f, d / "tables" / f.name)
    repo = Repo("way_repo")
    tell = ["--tables", d / "tables", "--repo", repo.dir]
    out = cli("plan", "--place", PLACE, "--out", d / "package", *tell)
    print(re.sub("^", "      | ", out.rstrip(), flags=re.M))
    items = json.loads((d / "package/plan.json").read_text())["items"]
    fakes = {n for x in items for n in x["names"]}
    print("      | " + cli("pack", repo.dir, "--from", d / "package", "--tables", d / "tables").strip().replace("\n", "\n      | "))
    odd = {items[0]["display"]: "slow", items[1]["display"]: "review", items[2]["display"]: "reject"}  # one of them Roblox does not want
    r = Roblox(lambda name, kind, n: "429" if n == 1 and hash(name) % 9 == 0 else "500" if n == 1 and kind != "sound" and hash(name) % 11 == 0 else odd.get(name, "ok"))
    code, log, made = repo.run(r, dry="false", limit=60)
    first = r.posts()
    print("      | first run, limit 60: " + log.strip().splitlines()[-1])
    out = cli("take", made, *tell)
    print("      | " + out.strip().replace("\n", "\n      | "))
    cli("pack", repo.dir, "--from", d / "package", "--tables", d / "tables")
    code, log, made = repo.run(r, dry="false")
    print("      | second run: " + log.strip().splitlines()[-1])
    out = cli("take", made, *tell)
    print("      | " + out.strip().replace("\n", "\n      | "))
    table = {k: v for f in (d / "tables").glob("ids*.json") for k, v in json.loads(f.read_text()).items()}
    no = set(items[2]["names"])
    for n in fakes:
        e = table[n]
        assert e["fake"] == (n in no), n
        if n not in no:
            a = r.assets[e["id"]]
            assert a["sha"] == upload.sha((d / "package" / next(x["file"] for x in items if n in x["names"])).read_bytes()) and 990000000000 <= e["was"] < 994000000000, n
    again = cli("plan", "--place", PLACE, "--out", d / "package2", *tell)
    left = json.loads((d / "package2/plan.json").read_text())
    assert not left["items"] and set(left["refused"]) == no | set(json.loads((d / "package/plan.json").read_text())["refused"]), again  # the place still has the old numbers: `was` and the table tell that they are done
    # Roblox gives the models back, the numbers of the meshes come out of them
    wait, n = json.loads((repo.dir / "ch1_upload/models.json").read_text()), 71000000000
    down, given = {}, {}
    (d / "models").mkdir()
    for i, names in wait.items():
        e, parts = table[names[0]], {}
        ready = MODELS and Path(MODELS) / f"{names[0]}.rbxm"
        f = d / "models" / f"{i}.rbxm"
        if ready and ready.exists():
            shutil.copy(ready, f)
            x = rbxm.File(f)
            parts = {k: (int(re.search(r"\d+", u)[0]), None) for k, u in zip(x.values("MeshPart", "Name").values(), x.values("MeshPart", "MeshContent").values())}
        else:
            big = max(max(table[f"{names[0]}/{m}"]["size"]) for m in e["meshes"])
            for m in e["meshes"]:
                n += 1
                parts[m] = (72000000000 + n, table[f"{names[0]}/{m}"]["size"])
            write_model(f, parts, scale=min(100, 2048 / big))
        down[i], given[i] = f, {k: v[0] for k, v in parts.items()}
    r = Roblox(models=down)
    code, log, made = repo.run(r, "ch1-meshes.yml")
    print("      | " + log.strip().splitlines()[-1])
    assert code == 0, log[-800:]
    out = cli("meshes", made, *tell)
    print("      | " + out.strip().replace("\n", "\n      | "))
    table = {k: v for f in (d / "tables").glob("ids*.json") for k, v in json.loads(f.read_text()).items()}
    for i, names in wait.items():
        for x in names:
            for m in table[x]["meshes"]:
                assert table[f"{x}/{m}"]["id"] == given[i][m] and not table[f"{x}/{m}"]["fake"], (x, m)
    out = cli("status", *tell)
    print("      | " + out.strip().replace("\n", "\n      | "))
    return f"{len(items)} files, {first} + {sum(r.sent.values())} requests, {len(wait)} models read"


TESTS = [workflow_is_careful, names_are_judged_the_same_on_both_sides, reader_understands_all_forms, rules_of_the_plan, numbers_come_back, mesh_numbers_come_back, only_the_owners_key, looking_uploads_nothing, limit_and_kinds,
         every_kind_of_answer, stops_after_20_fails, stops_after_the_third_no, sounds_are_counted, half_finished_goes_on, cancelled_run_keeps_its_numbers, stops_when_it_can_not_see_the_past, meshes_are_downloaded, the_whole_way]


def main():
    global PRIVATE, PLACE, MODELS
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("names", nargs="*")
    p.add_argument("--place", type=Path)
    p.add_argument("--private", type=Path, default=PRIVATE)
    p.add_argument("--models", type=Path)
    a = p.parse_args()
    PRIVATE, PLACE, MODELS = a.private, a.place and a.place.resolve(), a.models and a.models.resolve()
    W.mkdir(parents=True, exist_ok=True)
    ids, bad = (core.IDS, core.IDS_MINE), 0
    for t in TESTS:
        if a.names and t.__name__ not in a.names:
            continue
        begin = time.time()
        try:
            more = t()
            print(f"ok   {t.__name__}  {time.time() - begin:.0f} s" + (f"  {more}" if isinstance(more, str) else ""), flush=True)
        except Exception:
            bad += 1
            print(f"BAD  {t.__name__}\n" + traceback.format_exc()[-2500:], flush=True)
        core.IDS, core.IDS_MINE = ids
    print("ALL FINE" if not bad else f"{bad} BROKEN")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
