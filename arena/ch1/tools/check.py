#!/usr/bin/env python3
"""check.py [WORD ...] : looks through all sources without starting the engine (about 10 s).

  check.py                 everything, short
  check.py Control Voice   only what concerns files with these words in their path
  check.py --all           also the notes that are usually harmless (types, unused things, soft words)
  check.py --fast          without the type check (2 s)
BROKEN  (exit 1): does not compile, unknown module, unknown global, a function its module does not have, asset ids nobody knows, files missing in the store, forbidden words
LOOK    : probably a mistake: names nobody makes, wrong number of arguments, test switches, prints
OPEN    : files whose first line still has --STUB, scripts that are switched off, TODO
"""
import argparse, json, re, subprocess, sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core, build, assets
from core import CH1, LUAU, SCRATCH, Table, Trouble

WORK = SCRATCH / "cache/check"

# ---- words no player may ever see or hear (owner's rules, taste.md 3 I and J)
HARD = {
    "alcohol": r"alcohol\w*|beers?|wines?|whiske?ys?|vodka|rum|tequila|liquor|booze|bourbon|brandy|champagne|cocktails?|drunk\w*|hangover|bars?|pubs?|saloon|tavern|brewery",
    "tobacco": r"cigar\w*|tobacco|smokers?|smoking|vape\w*|ashtray\w*",
    "drugs": r"drugs?|cocaine|coke|heroin|meth|weed|dope|junkies?|narcotics?|overdose",
    "blood": r"blood\w*|bleed\w*|bled|gore|gory|guts|corpses?|wounds?|wounded|scars?|slaughter\w*|behead\w*|tortur\w*|suicide",
    "death screen": r"you died|you are dead|you're dead|wasted",
    "swearing": r"fuck\w*|shit\w*|bitch\w*|bastards?|asshole|crap|goddamn|whore|slut",
    "real names": r"coca.?cola|pepsi|mcdonald\w*|nike|adidas|toyota|chevrolet|mercedes|bmw|iphone|samsung|google|youtube|tiktok|instagram|whatsapp|netflix|payday|rockstar|red dead|call of duty|max payne",
}
SOFT = r"kill\w*|murder\w*|dead|die[sd]?|dying|death|burn(?:ed|ing|s|t)?|pain|scream\w*|beg(?:ged|ging)|police|cops?|kids?|child(?:ren)?|hell|smoke|pills?|powder|god|jesus|damn\w*|remington|glock|beretta|kalashnikov"
FINE = r"gold bars?|crow ?bars?|steel bars?|bars? of gold|window bars|behind bars|candy bars?|chocolate bars?|burn(?:er|ers)?\b"  # no place to drink
HARD_RE = [(k, re.compile(r"(?<![\w'])(?:" + v + r")(?![\w])", re.I)) for k, v in HARD.items()]
SOFT_RE = re.compile(r"\b(?:" + SOFT + r")\b", re.I)
FINE_RE = re.compile(FINE, re.I)

STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"|\'((?:[^\'\\\n]|\\.)*)\'|\[(=*)\[(.*?)\]\3\]|`((?:[^`\\]|\\.)*)`', re.S)
NOT_SHOWN = re.compile(r"\b(warn|error|print|assert|tell|K\.say|T\.log)\b *\(")
SHOWN = re.compile(r"[Tt]ext\s*=|[Tt]itle\s*=|[Ll]ine\s*=|[Cc]aption|[Hh]int|[Oo]bjective|HudText|Subtitle|[Nn]ote\s*=|[Ww]ord\s*\(|Ui\.\w+\(")


def uncomment(src):
    """the source without comments, same line numbers"""
    out, i = [], 0
    for m in re.finditer(r'--\[(=*)\[.*?\]\1\]|--[^\n]*|"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'|\[(=*)\[.*?\]\2\]|`(?:[^`\\]|\\.)*`', src, re.S):
        out.append(src[i:m.start()])
        out.append(re.sub(r"[^\n]", " ", m[0]) if m[0].startswith("--") else m[0])
        i = m.end()
    out.append(src[i:])
    return "".join(out)


def line_of(src, pos):
    return src.count("\n", 0, pos) + 1


class Report:
    def __init__(s, want):
        s.want, s.d = want, defaultdict(list)

    def add(s, level, title, file, text, line=None):
        if s.want and not any(w.lower() in file.lower() for w in s.want):
            return
        x = f"{file}{f':{line}' if line else ''}  {text}"
        if x not in s.d[(level, title)]:
            s.d[(level, title)].append(x)


def compile_all(files, r):
    for i in range(0, len(files), 40):
        p = subprocess.run([str(LUAU / "luau-compile"), "--null", *[str(f) for f in files[i:i + 40]]], capture_output=True, text=True)
        for l in (p.stdout + p.stderr).splitlines():
            m = re.match(r"(.+?)\((\d+),(\d+)\): (.*)", l)
            if m:
                r.add("BROKEN", "does not compile", short(m[1]), m[4], m[2])
            elif "rror" in l:
                r.add("BROKEN", "does not compile", "?", l)


def short(f):
    f = str(f)
    return f[len(str(CH1)) + 1:] if f.startswith(str(CH1)) else f


def sourcemap(list_):
    root = {"name": "TheHit", "className": "DataModel", "children": []}

    def child(n, name, cls):
        for c in n["children"]:
            if c["name"] == name:
                return c
        c = {"name": name, "className": cls, "children": []}
        n["children"].append(c)
        return c
    for s in list_:
        n = root
        for i, w in enumerate(s["parent"]):
            n = child(n, w, w if i == 0 or w.startswith("StarterPlayerS") else "ScreenGui" if w == "MainMenu" else "Folder")
        child(n, s["name"], s["class"])["filePaths"] = [s["file"]]
    return root


HIDE = re.compile(r"Function 'x?pcall'|not found in table|Cannot add property|LocalUnused|FunctionUnused|ImportUnused|MisleadingAndOr|cannot be compared with|not compatible|None of the union|Expected this to be|caused by|in union|LocalShadow|could be nil|Unknown type|^\s")
REAL = re.compile(r"Unknown require|Unknown global|SyntaxError|UnknownGlobal")


def types(list_, r, everything):
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK / "sourcemap.json").write_text(json.dumps(sourcemap(list_)))
    (WORK / ".luaurc").write_text('{"languageMode":"nonstrict","lint":{"*":true,"LocalShadow":false,"SameLineStatement":false,"MultiLineStatement":false,"ImplicitReturn":false}}')
    p = subprocess.run([str(LUAU / "luau-lsp"), "analyze", f"--definitions=@roblox={LUAU}/globalTypes.d.luau", f"--sourcemap={WORK}/sourcemap.json",
                        f"--base-luaurc={WORK}/.luaurc", "--no-strict-dm-types", *sorted({str(CH1 / s["file"]) for s in list_})], capture_output=True, text=True, cwd=str(CH1))
    for l in (p.stdout + "\n" + p.stderr).splitlines():
        m = re.match(r"(.+?)(?: \[[^\]]*\])?\((\d+),(\d+)\): (.*)", l)
        if not m:
            continue
        file, text = short(m[1]), re.sub(r"^TypeError: ", "", m[4])
        if REAL.search(text):
            r.add("BROKEN", "unknown module or name", file, text, m[2])
        elif not HIDE.search(text):
            r.add("LOOK", "types", file, text[:170], m[2])
        elif everything:
            r.add("NOTE", "types", file, text[:170], m[2])


REQUIRE = re.compile(r"\blocal\s+(\w+)\s*(?::[^=\n]+)?=\s*require\(([^\n]*?)\)\s*(?:$|\n|;|local|--)")
BUILTIN = {"new", "clone", "fromString"}


def modules(list_, codes, r):
    """M.name of a require'd module: is there such a name in the file of M?"""
    byname = defaultdict(list)
    for s in list_:
        if s["class"] == "ModuleScript":
            byname[s["name"]].append(s)
    uses, writes, words = [], defaultdict(set), {}
    for s in list_:
        code = codes[s["file"]]
        for m in REQUIRE.finditer(code):
            var, path = m[1], m[2]
            names = re.findall(r"[\"'](\w+)[\"']|\.(\w+)|(\w+)", path)
            names = [a or b or c for a, b, c in names]
            names = [n for n in names if n in byname]
            if not names or len(byname[names[-1]]) != 1:
                continue
            mod = byname[names[-1]][0]
            if mod["file"] == s["file"]:
                continue
            if mod["file"] not in words:
                c = codes[mod["file"]]
                words[mod["file"]] = (set(re.findall(r"\w+", c)), bool(re.search(r"setmetatable\(|\w\[[^\]\"']+\]\s*=[^=]|return require", c)))
            for u in re.finditer(r"(?<![\w.:])" + re.escape(var) + r"\s*[.:]\s*(\w+)", code):
                if re.match(r"\s*(,[^=\n]*)?=[^=]", code[u.end():u.end() + 200]):  # somebody else writes it into the module
                    writes[mod["file"]].add(u[1])
                else:
                    uses.append((s["file"], line_of(code, u.start()), var, u[1], mod["file"]))
    for file, line, var, k, mod in uses:
        have, open_ = words[mod]
        if k not in have and k not in writes[mod]:
            r.add("LOOK" if open_ else "BROKEN", "the module has no such name", file, f"{var}.{k} is not in {mod}", line)


# names Roblox makes itself
ROBLOX = set("""Humanoid HumanoidRootPart Animator Animate Torso Head Health PlayerGui PlayerScripts PlayerModule ControlModule CameraModule Backpack StarterGear leaderstats Handle Camera Terrain
Left Right Arm Leg RightHand LeftHand RootJoint Neck HumanoidDescription Status Sound TouchGui TouchControlFrame JumpButton DynamicThumbstickFrame ThumbstickStart ThumbstickEnd Freecam Attachment StarterPlayerScripts StarterCharacterScripts ScreenGui
RbxCharacterSounds BodyColors Shirt Pants CharacterMesh Mesh face Running Climbing Died FreeFalling GettingUp Jumping Landing Splash Swimming PlayerScriptsLoader CoreGui RobloxGui Chat""".split()) | {"Left Arm", "Right Arm", "Left Leg", "Right Leg", "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip"}


def names(list_, codes, extra, r):
    """WaitForChild("X") without a time limit and nobody makes X = it hangs for ever"""
    made = set(ROBLOX) | {s["name"] for s in list_} | {w for s in list_ for w in s["parent"]}
    for n, e in Table().d.items():
        made |= {e.get("mesh"), n.split("/")[-1]}
    asks = []
    for file, code in {**codes, **extra}.items():
        spans = set()
        for m in re.finditer(r":\s*(WaitForChild|FindFirstChild|FindFirstAncestor)\(\s*([\"'])([^\"']+)\2\s*(,?)", code):
            spans.add(m.start(3))
            if m[1] == "WaitForChild" and not m[4]:
                asks.append((file, line_of(code, m.start()), m[3]))
        for m in STRING.finditer(code):
            i = 1 if m[1] is not None else 2 if m[2] is not None else 4 if m[4] is not None else 5
            if m.start(i) not in spans:
                made.add(m[i])
        made |= set(re.findall(r"\bName\s*=\s*[\"']([^\"']+)", code))
        made |= set(re.findall(r"\b(\w+)\s*=\s*\{", code))  # tables whose keys become names
    for f, l, n in asks:
        if n not in made and f in codes:
            r.add("LOOK", "waits for something nobody makes (WaitForChild without a time limit)", f, f'"{n}"', l)


def ids(codes, r):
    known = {str(e["id"]): n for n, e in Table().d.items()}
    content = core.HOME / ".local/share/rustudio/studio/content"
    for file, code in codes.items():
        for m in re.finditer(r"(?<![\w.])(\d{9,16})(?![\w.])|rbxasset://([\w/.\- ]+)", re.sub(r'mouth = "\d*"', lambda x: " " * len(x[0]), code)):  # lip tables are digits, no asset numbers
            if m[1]:
                if m[1] not in known and m[1][0] != "0" and m[1] not in ("2147483647", "2147483648", "4294967295") and not re.search(r"(seed|Seed|SEED|time|Random)[^\n]*$", code[max(0, m.start() - 40):m.start()]):
                    r.add("BROKEN", "asset id that is not in assets/ids.json", file, m[1], line_of(code, m.start()))
            elif m[2] == "fonts/leftarm.mesh":  # the engine gives asset 12221505, it is in the store
                pass
            elif content.exists() and not (content / m[2]).exists() and not (content.parent / "PlatformContent/pc" / m[2]).exists():
                r.add("LOOK", "file Roblox does not bring along", file, "rbxasset://" + m[2], line_of(code, m.start()))
    for i in assets.missing():
        r.add("BROKEN", "asset without a file in the store (tools/assets.py fill)", "assets/ids.json", str(i))


def shown(file, code):
    """(line, text) of the strings a player may see"""
    every = "/missions/" in file or Path(file).stem in ("Barks", "Lines", "CutData")
    for m in STRING.finditer(code):
        t = next(x for x in (m[1], m[2], m[4], m[5]) if x is not None)
        if not re.search(r"[A-Za-z]{2}", t):
            continue
        a = code.rfind("\n", 0, m.start()) + 1
        b = code.find("\n", m.end())
        line = code[a:b if b > 0 else len(code)]
        if NOT_SHOWN.search(line):
            continue
        before = code[max(a, m.start() - 60):m.start()]
        if every and not re.fullmatch(r"[A-Z]?[a-z]+(?:[A-Z]\w*)*|\w*_\w*", t) or " " in t.strip() or (re.search(r"[Tt]ext\s*=\s*$", before) if file.startswith("build/") else SHOWN.search(before)):
            yield line_of(code, m.start()), t


def say_words(file, line, t, r, everything):
    plain = FINE_RE.sub(" ", t)
    for k, w in HARD_RE:
        m = w.search(plain)
        if m:
            r.add("BROKEN", "a word that may not be shown", file, f"'{m[0]}' ({k}) in: {t.strip()[:110]}", line)
    m = SOFT_RE.search(plain)
    if m and everything:
        r.add("NOTE", "words to think about", file, f"'{m[0]}' in: {t.strip()[:110]}", line)


def story(r, everything):
    """all words in story/*.json"""
    def walk(v, where, f):
        if isinstance(v, dict):
            for k, x in v.items():
                if k not in ("note", "notes", "why", "order", "kind", "source", "old"):
                    walk(x, f"{where}.{k}" if where else k, f)
        elif isinstance(v, list):
            for i, x in enumerate(v):
                walk(x, f"{where}.{i}", f)
        elif isinstance(v, str) and " " in v:
            say_words(f, None, f"{v}  [{where}]", r, everything)
    for f in sorted((CH1 / "story").glob("script_*.json")):
        try:
            walk(json.loads(f.read_text()), "", short(f))
        except ValueError as e:
            r.add("BROKEN", "json that can not be read", short(f), str(e))


TESTS = [(r"\bSHOW_TEST\b|\bDEBUG\s*=\s*true|\bTEST\w*\s*=\s*true", "a test switch is on"), (r"(?<![\w.])_G\s*[.\[]", "_G: a way in for tests"),
         (r"\b(?:ammo|Ammo|reserve|Reserve|RESERVE)\s*=\s*(?:500|999|9999)\b", "test ammunition"), (r"(?<![\w.:])(?:wait|spawn|delay)\(", "old wait/spawn/delay, take task."),
         (r"(?<![\w.:])print\(", "print"), (r"GunTuner|EnemyTestYard|BugReport", "name of a test tool")]


def left(list_, codes, r):
    for s in list_:
        first = s["source"].split("\n", 1)[0]
        if "--STUB" in first or "-- STUB" in first:
            m = re.search(r"owner: job ([\w-]+)", first)
            r.add("OPEN", "still a stub", s["file"], f"({m[1]})" if m else first[:90])
        if s["off"]:
            r.add("OPEN", "switched off", s["file"], s["off"][:140])
        for m in re.finditer(r"--[^\n]*\b(TODO|FIXME|XXX)\b[^\n]*", s["source"]):
            r.add("OPEN", "TODO", s["file"], m[0][:140], line_of(s["source"], m.start()))
        if s["file"].startswith("dev/"):
            continue
        for w, text in TESTS:
            found = list(re.finditer(w, codes[s["file"]]))
            if found:
                r.add("LOOK", "left from testing", s["file"], text + (f" ({len(found)} times)" if len(found) > 1 else ""), line_of(codes[s["file"]], found[0].start()))


def check(want=(), everything=False, fast=False):
    r = Report(want)
    try:
        list_ = build.scripts(True)
    except Trouble as e:
        r.add("BROKEN", "sources", "src", str(e))
        return r
    codes = {s["file"]: uncomment(s["source"]) for s in list_}
    steps = {short(f): uncomment(f.read_text()) for f in sorted((CH1 / "build").glob("*.lua"))}
    files = [CH1 / s["file"] for s in list_] + sorted((CH1 / "build").glob("*.lua")) + [CH1 / "tools/bot.lua", CH1 / "tools/doctor.lua"]
    compile_all(files, r)
    modules(list_, codes, r)
    names(list_, codes, steps, r)
    ids({**codes, **steps}, r)
    for f, code in {**codes, **steps}.items():
        if f.startswith("dev/"):
            continue
        for line, t in shown(f, code):
            say_words(f, line, t, r, everything)
    story(r, everything)
    left(list_, codes, r)
    try:
        for s in build.manifest():
            s.files()
    except Trouble as e:
        r.add("BROKEN", "build/manifest.txt", "build/manifest.txt", str(e))
    if not fast:
        types(list_, r, everything)
    r.count = len(list_)
    return r


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("want", nargs="*", help="only files with this in their path")
    p.add_argument("--all", action="store_true", help="also harmless notes, and lists without an end")
    p.add_argument("--fast", action="store_true", help="without the type check")
    a = p.parse_args()
    r = check(a.want, a.all, a.fast)
    bad = 0
    for level in ("BROKEN", "LOOK", "NOTE", "OPEN"):
        for (l, title), items in r.d.items():
            if l != level:
                continue
            bad += len(items) if level == "BROKEN" else 0
            print(f"{level}: {title} ({len(items)})")
            top = 14 if level == "LOOK" and not a.all else 1000
            for x in sorted(items)[:top]:
                print("   ", x[:260])
            if len(items) > top:
                print(f"    ... {len(items) - top} more (--all)")
    print(f"{'BAD' if bad else 'OK'}: {bad} broken things in {getattr(r, 'count', 0)} scripts, {sum(len(v) for k, v in r.d.items() if k[0] == 'LOOK')} to look at, {len(r.d.get(('OPEN', 'still a stub'), []))} stubs")
    return 1 if bad else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Trouble as e:
        print("ERROR", e)
        sys.exit(2)
