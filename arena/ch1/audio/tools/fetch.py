#!/usr/bin/env python3
"""fetch.py: finds and loads CC0 recordings of freesound.org without a login (the free HQ preview of a sound, about 200 kbit/s).

  fetch.py search "words" [--long MAX_S] [--min S] [--pages N]    what there is: only licence CC0, only numbers under 690000 (older than the sound generators)
  fetch.py get ID[=AUTHOR] ...                                    reads the page of the sound (licence!), then loads it
  fetch.py list                                                   what is here

Every sound's own page is read before it is used: licence, author, title, length go into audio/sources.json, that is where CREDITS.md comes from.
The recordings themselves are not in git (HIT_SOUNDS, default: the scratch folder), sources.json is enough to load them again.
"""
import html, json, os, re, subprocess, sys, time, urllib.parse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

AUDIO = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(AUDIO.parent / "tools"))
import core

RAW = Path(os.environ.get("HIT_SOUNDS", core.SCRATCH / "work_sound/prev"))
BOOK = AUDIO / "sources.json"
NEWEST = 690000  # freesound numbers of mid 2023: later ones may come out of a generator
PACE = float(os.environ.get("PACE", 2.0))
MOST = 4_300_000  # bytes of one recording: about three minutes are enough
_last = [0.0]


def get(url, out=None):
    for k in range(5):
        time.sleep(max(0, _last[0] + PACE - time.time()))
        _last[0] = time.time()
        r = subprocess.run(["curl", "-sSL", "-m", "90", "-w", "%{http_code}", "-o", str(out or "/dev/stdout"), url], capture_output=True)
        code = r.stdout[-3:].decode("ascii", "replace")
        if code == "200":
            return r.stdout[:-3].decode("utf-8", "replace") if out is None else True
        if code == "404":
            return None
        time.sleep(8 * (k + 1))
    print(f"{url}: {code} {r.stderr.decode()[:200]}", flush=True)
    return None


def book():
    return json.loads(BOOK.read_text()) if BOOK.exists() else {}


def keep(d):
    BOOK.write_text(json.dumps(dict(sorted(d.items(), key=lambda q: int(q[0]))), indent=0, ensure_ascii=False) + "\n")


def search(words, longest=None, shortest=None, pages=1):
    out = []
    for p in range(1, pages + 1):
        f = 'license:"Creative Commons 0"'
        if longest or shortest:
            f += f" duration:[{shortest or 0} TO {longest or '*'}]"
        t = get("https://freesound.org/search/?" + urllib.parse.urlencode({"q": words, "f": f, "s": "score", "page": p}))
        for m in re.finditer(r'data-sound-id="(\d+)"\s+data-username="([^"]*)".*?data-mp3="([^"]+)".*?data-title="([^"]*)".*?data-duration="([^"]*)"', t or "", re.S):
            i, who, mp3, title, sec = m.groups()
            if int(i) < NEWEST and i not in [o[0] for o in out]:
                out.append((i, html.unescape(who), html.unescape(title), round(float(sec or 0), 1)))
    return out


def one(i, who=None):
    """page and licence. Returns (what to say, address of the recording or None)"""
    b = book()
    if i in b and have(i):
        return "here", None
    who = who or (b.get(i) or {}).get("author") or "x"
    t = get(f"https://freesound.org/people/{urllib.parse.quote(who)}/sounds/{i}/")
    if not t:
        return "GONE (no page)", None
    lic = re.search(r"https?://creativecommons\.org/[\w/.\-]+", t)
    lic = lic[0] if lic else ""
    m = re.search(r'data-sound-id="%s"\s+data-username="([^"]*)".*?data-mp3="([^"]+)".*?data-title="([^"]*)".*?data-duration="([^"]*)"' % i, t, re.S)
    if not m:
        return "NOT READ (page looks different)", None
    if "publicdomain/zero" not in lic:
        return f"NOT CC0: {lic}", None
    author, mp3, title, sec = [html.unescape(x) for x in m.groups()]
    by = re.search(r'property="og:title" content="(?:[^"]*) by ([^"]+)"', t)
    author = author or html.unescape(by[1] if by else who)
    b[i] = {"title": title, "author": author, "seconds": round(float(sec), 2), "licence": "CC0 1.0", "licence_url": lic, "page": f"https://freesound.org/people/{urllib.parse.quote(author)}/sounds/{i}/", "read": time.strftime("%Y-%m-%d")}
    keep(b)
    return f"ok  {author} | {title} | {float(sec):.1f} s", mp3.replace("-lq.mp3", "-hq.mp3")


def have(i):
    f = RAW / f"{i}.mp3"
    return f.exists() and f.stat().st_size > 1000


def load(i, url):
    """one recording. The server gives about 80 kB a second to each connection, so four go at once"""
    RAW.mkdir(parents=True, exist_ok=True)
    for k in range(4):
        r = subprocess.run(["curl", "-fsSL", "-m", "600", "-r", f"0-{MOST}", "-o", str(RAW / f"{i}.part"), url], capture_output=True, text=True)
        if r.returncode == 0:
            (RAW / f"{i}.part").rename(RAW / f"{i}.mp3")
            return
        time.sleep(5 * (k + 1))
    print(i, "NOT LOADED:", r.stderr.strip()[:200], flush=True)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["search"]:
        w, o = a[1], dict(zip(a[2::2], a[3::2]))
        for s in search(w, o.get("--long"), o.get("--min"), int(o.get("--pages", 1))):
            print(*s, sep=" | ")
    elif a[:1] == ["get"]:
        with ThreadPoolExecutor(4) as pool:
            for x in a[1:]:
                i, _, who = x.partition("=")
                say, url = one(i, who or None)
                print(i, say, flush=True)
                if url and not have(i):
                    pool.submit(load, i, url)
    elif a[:1] == ["list"]:
        for i, d in book().items():
            print(i, d["author"], d["title"], d["seconds"], "" if (RAW / f"{i}.mp3").exists() else "NOT LOADED", sep=" | ")
    else:
        print(__doc__)
