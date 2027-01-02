"""Reads the words of the game: src/missions/<ID>_Words.lua (made by tools/script2words.py, story/fixes.json is already in them),
Barks.lua, and the json scripts of the writers. So the voice says exactly what stands on the screen."""
import glob
import json
import os
import re

from .where import GAME

TOKEN = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"((?:[^"\\]|\\.)*)"|([A-Za-z_]\w*)|(-?\d+(?:\.\d+)?)|(\S)', re.S)


def table(text, start):
    """The Lua table that opens at `start` (only words, numbers and tables). Lists get the keys 1, 2, 3."""
    toks = [(m.group(1), m.group(2) or m.group(3), m.group(4)) for m in TOKEN.finditer(text, start) if m.lastindex]
    i = 0

    def value():
        nonlocal i
        s, w, c = toks[i]
        i += 1
        if s is not None:
            return re.sub(r"\\(.)", lambda m: " " if m.group(1) in "nt" else m.group(1), s)
        if c != "{":
            return w
        d, n = {}, 0
        while toks[i][2] != "}":
            if toks[i][2] in (",", ";"):
                i += 1
            elif toks[i][2] == "[":
                key = toks[i + 1][0] if toks[i + 1][0] is not None else toks[i + 1][1]
                i += 4                                          # [ key ] =
                d[key] = value()
            elif toks[i][1] and toks[i + 1][2] == "=":
                key = toks[i][1]
                i += 2
                d[key] = value()
            else:
                n += 1
                d[n] = value()
        i += 1
        return d
    return value()


def lua_table(path, name):
    """The table that stands behind `name =` in a Lua file, None = there is none."""
    s = open(path, encoding="utf-8").read()
    m = re.search(r'(?:\["%s"\]|\b%s)\s*=\s*\{' % (name, name), s)
    return table(s, m.end() - 1) if m else None


def all_files():
    return sorted(glob.glob(os.path.join(GAME, "src", "missions", "*_Words.lua")))


def stories():
    out = {}
    for f in sorted(glob.glob(os.path.join(GAME, "story", "script_*.json"))):
        try:
            out[f] = json.load(open(f, encoding="utf-8"))
        except ValueError:                                       # somebody writes it right now
            print("  not readable now, left out:", f)
    return out


def men_table(own):
    """Which voice every numbered man has: what the writers say (cast, or voice of a line), else our own table in cast.json."""
    men = dict(own or {})
    for d in stories().values():
        say = {l.get("who"): l["voice"] for l in d.get("lines", {}).values() if l.get("voice")}
        say.update({w: c["voice"] for w, c in (d.get("cast") or {}).items() if isinstance(c, dict) and c.get("voice")} if isinstance(d.get("cast"), dict) else {})
        men.update({w: v for w, v in say.items() if re.fullmatch(r"M\d+_\d+", str(w))})
    return men


def longest():
    """Seconds a line may take at most (the film runs by its own clock)."""
    return {i: float(l["longest"]) for d in stories().values() for i, l in d.get("lines", {}).items() if l.get("longest")}


def read(paths, men=None):
    """Lines out of *_Words.lua, script_*.json, {"lines": ...}, or a plain list. -> list of dicts id who text say mood fx src"""
    out, seen, men = [], set(), men or {}

    def add(d, part, src):
        d = {k: d.get(k) for k in ("id", "who", "text", "say", "mood", "fx")}
        d["id"], d["src"] = str(d["id"]).replace(":", "_"), os.path.basename(src)
        if part and not d["id"].upper().startswith(part.upper() + "_") and not re.match(r"(?i)([MH]\d+|B)_", d["id"]):
            d["id"] = part + "_" + d["id"]
        if d["id"] in seen:
            raise SystemExit(f"two lines have the id {d['id']} ({src})")
        seen.add(d["id"])
        d["by"] = str(d["who"])
        d["who"] = men.get(d["by"], d["by"])
        if re.search(r"[A-Za-z0-9]", d["say"] or d["text"] or ""):
            out.append(d)

    for p in paths:
        for f in sorted(glob.glob(p)) or [p]:
            if f.endswith(".lua"):
                part = re.sub(r"_Words$", "", os.path.splitext(os.path.basename(f))[0])
                for i, d in (lua_table(f, "lines") or {}).items():
                    add(dict(d, id=i), part, f)
                continue
            o = json.load(open(f, encoding="utf-8"))
            part = o.get("mission") if isinstance(o, dict) else None
            o = o.get("lines", o) if isinstance(o, dict) else o
            for i, d in (o.items() if isinstance(o, dict) else [(None, d) for d in o]):
                d = dict(d, id=d.get("id") or i)
                add(d, part, f)
    return out
