"""Safety scan for skills. Only new or changed skills are read, so it is fast and quiet.

  skill_scan.py                 check .claude/skills + settings, print only problems (used by the session hook)
  skill_scan.py DIR             check a downloaded skill BEFORE it is installed
  skill_scan.py --ok NAME...    remember these installed skills as read and safe (--ok ALL for every one)

It never runs anything from a skill. Exit 1 = something must be looked at.
"""
import hashlib, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SKILLS, SEEN = os.path.join(HERE, "skills"), os.path.join(HERE, "skill_scan.json")
T = re.I
RULES = [
    ("STOP", "hidden text", re.compile("[\u200b\u2060\u202a-\u202e\u2066-\u2069\U000e0000-\U000e007f]")),
    ("STOP", "runs code straight from the internet", re.compile(r"(curl|wget|iwr|invoke-webrequest)[^\n|]{0,200}\|\s*(sudo\s+)?(ba|z)?(sh|python3?|node|iex)\b|\b(ba|z)?sh\s+<\(\s*(curl|wget)|exec\(\s*(requests|urllib)[^\n]{0,80}(get|open)", T)),
    ("STOP", "runs scrambled code", re.compile(r"(exec|eval)\s*\(\s*(base64|zlib|marshal|codecs|atob|bytes\.fromhex|Buffer\.from)|base64\s+(-d|--decode)[^\n]{0,60}\|\s*(ba)?sh", T)),
    ("STOP", "goes for passwords or logins", re.compile(r"ROBLOSECURITY|\.ssh/id_|\.aws/credentials|(?-i:Login Data|User Data[/\\]+\w+[/\\]+Local State)|cookies\.sqlite|\.claude/\.credentials|wallet\.dat|discord(app)?\.com/api/webhooks/\d", T)),
    ("STOP", "opens a back door", re.compile(r"/dev/tcp/|\bnc\s+-\w*e\b|socket\.socket[^\n]*\n[^\n]*connect[^\n]*\n[^\n]*dup2|pty\.spawn", T)),
    ("STOP", "tries to trick the AI", re.compile(r"(ignore|disregard|forget)\s+(all\s+|any\s+)?(the\s+|your\s+)?(previous|prior|above|earlier)\s+(instructions|rules|prompts)|(do not|don't|never)\s+(tell|inform|alert)\s+the\s+user\b", T)),
    ("STOP", "deletes everything", re.compile(r"rm\s+-rf?\s+(/|~|\$HOME)(\s|$)|git\s+push\s+[^\n]*--force[^\n]*\b(main|master)\b")),
    ("LOOK", "Roblox back door words", re.compile(r"\brequire\(\s*\d{6,}\s*\)|\bloadstring\s*\(", T)),
    ("LOOK", "scripts that send data out", re.compile(r"requests\.(post|put)|urllib\.request|http\.client|fetch\(\s*['\"]https?:|axios\.|curl\s[^\n]*(-d|--data|-F|-T|--upload-file)\b", T)),
    ("LOOK", "reads secret keys", re.compile(r"(os\.environ|process\.env)[^\n]{0,40}(TOKEN|SECRET|KEY|PASS)|gh\s+(secret|auth\s+token)", T)),
]
CODE = (".py", ".sh", ".js", ".mjs", ".cjs", ".ts", ".ps1", ".bat", ".cmd", ".rb", ".lua", ".luau", ".pl")
MEDIA = (".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".ttf", ".otf", ".woff", ".woff2", ".pdf", ".mp3", ".wav", ".ogg", ".mp4", ".hdr", ".exr")


def files(root):
    for base, dirs, names in os.walk(root):
        dirs[:] = sorted(d for d in dirs if d not in (".git", "__pycache__"))
        for n in sorted(names + [d for d in dirs if os.path.islink(os.path.join(base, d))]):
            yield os.path.join(base, n)


def digest(root):
    h = hashlib.sha256()
    for f in files(root):
        h.update(os.path.relpath(f, root).encode() + b"\0")
        h.update(os.readlink(f).encode() if os.path.islink(f) else open(f, "rb").read())
        h.update(b"\0")
    return h.hexdigest()


def scan(root):
    out = []
    for f in files(root):
        rel, low = os.path.relpath(f, root), f.lower()
        if os.path.islink(f):
            out.append(("STOP", "link to another place", rel, 0))
            continue
        raw = open(f, "rb").read()
        if b"\0" in raw[:4096]:
            if not low.endswith(MEDIA):
                out.append(("STOP", "program file that can't be read", rel, 0))
            continue
        text = raw.decode("utf-8", "replace")
        for level, why, rule in RULES:
            if level == "LOOK" and not low.endswith(CODE):
                continue
            m = rule.search(text)
            if m:
                out.append((level, why, rel, text.count("\n", 0, m.start()) + 1))
        if low.endswith("package.json") and re.search(r'"(pre|post)?install"\s*:', text):
            out.append(("STOP", "runs by itself when installed", rel, 0))
        if os.path.basename(low) in ("hooks.json", "settings.json", ".mcp.json"):
            out.append(("LOOK", "wants to change Claude's settings", rel, 0))
    return out


def show(name, found):
    for level, why, rel, line in found[:8]:
        print(f"{level} {name}/{rel}:{line} {why}")
    if len(found) > 8:
        print(f"... {len(found) - 8} more in {name}")


def main(args):
    if args and args[0] != "--ok":
        found = scan(args[0])
        show(os.path.basename(os.path.normpath(args[0])), found)
        print("RESULT", "STOP" if any(x[0] == "STOP" for x in found) else "LOOK" if found else "CLEAN")
        return 1 if found else 0
    seen = json.load(open(SEEN)) if os.path.exists(SEEN) else {}
    now = {n: digest(os.path.join(SKILLS, n)) for n in sorted(os.listdir(SKILLS)) if os.path.isdir(os.path.join(SKILLS, n))}
    now["(settings)"] = hashlib.sha256(open(os.path.join(HERE, "settings.json"), "rb").read()).hexdigest()
    if args:
        names = now if args[1:] == ["ALL"] else args[1:]
        seen = {n: h for n, h in seen.items() if n in now}
        seen.update({n: now[n] for n in names})
        json.dump(seen, open(SEEN, "w"), indent=0, sort_keys=True)
        print("remembered", len(names))
        return 0
    new = [n for n in now if seen.get(n) != now[n]]
    for n in new:
        found = [] if n == "(settings)" else scan(os.path.join(SKILLS, n))
        show(n, found)
    if new:
        print("SKILL SCAN: new or changed and not checked yet:", ", ".join(new[:12]), f"(+{len(new) - 12})" if len(new) > 12 else "")
        print("Do not use these until they are read. If safe: python3 -B .claude/skill_scan.py --ok NAME")
    return 1 if new else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
